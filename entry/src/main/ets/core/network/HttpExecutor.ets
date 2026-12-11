import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  ExecutionHistoryModel,
  KeyValueItem,
  ShortcutExecutionResult,
  ShortcutModel,
  TriggerSource,
  VariableModel,
  generateId
} from '../../data/model/ShortcutModels';
import { AppRepository } from '../../data/repository/AppRepository';
import { VariableResolver } from '../variable/VariableResolver';

const DOMAIN = 0x0002;
const TAG = 'HttpExecutor';

export class HttpExecutor {
  static async execute(
    shortcut: ShortcutModel,
    variables: VariableModel[],
    triggerSource: TriggerSource,
    runtimeOverrides?: Record<string, string>
  ): Promise<ShortcutExecutionResult> {
    const startTime = Date.now();
    const resolved = VariableResolver.resolveShortcut(shortcut, variables, runtimeOverrides);
    const finalUrl = HttpExecutor.appendQueryParams(resolved.url, resolved.queryParams);

    const reqHeaders: rcp.RequestHeaders = {};
    const headerRecord: Record<string, string> = {};
    for (const h of resolved.headers) {
      if (h.enabled && h.key.trim().length > 0) {
        reqHeaders[h.key.trim()] = h.value;
        headerRecord[h.key.trim()] = h.value;
      }
    }

    if (shortcut.authType === 'basic' && resolved.authUsername.length > 0) {
      const encoded = HttpExecutor.encodeBase64(`${resolved.authUsername}:${resolved.authPassword}`);
      reqHeaders['Authorization'] = `Basic ${encoded}`;
      headerRecord['Authorization'] = 'Basic ******';
    } else if (shortcut.authType === 'bearer' && resolved.authToken.length > 0) {
      reqHeaders['Authorization'] = `Bearer ${resolved.authToken}`;
      headerRecord['Authorization'] = 'Bearer ******';
    }

    let requestBody: string | undefined = undefined;
    if (shortcut.method !== 'GET' && shortcut.method !== 'HEAD') {
      if (shortcut.bodyType === 'json') {
        if (!HttpExecutor.hasHeaderIgnoreCase(headerRecord, 'Content-Type')) {
          reqHeaders['Content-Type'] = 'application/json; charset=utf-8';
          headerRecord['Content-Type'] = 'application/json; charset=utf-8';
        }
        requestBody = resolved.body;
      } else if (shortcut.bodyType === 'form') {
        if (!HttpExecutor.hasHeaderIgnoreCase(headerRecord, 'Content-Type')) {
          reqHeaders['Content-Type'] = 'application/x-www-form-urlencoded; charset=utf-8';
          headerRecord['Content-Type'] = 'application/x-www-form-urlencoded; charset=utf-8';
        }
        requestBody = resolved.body;
      } else if (shortcut.bodyType === 'raw') {
        requestBody = resolved.body;
      }
    }

    const timeoutMs = shortcut.timeoutMs > 0 ? shortcut.timeoutMs : 15000;
    const config: rcp.Configuration = {
      transfer: {
        autoRedirect: shortcut.followRedirects,
        timeout: {
          connectMs: timeoutMs,
          transferMs: timeoutMs
        }
      }
    };

    const session = rcp.createSession({ requestConfiguration: config });
    try {
      const request = new rcp.Request(finalUrl, shortcut.method, reqHeaders, requestBody);
      const response: rcp.Response = await session.fetch(request);
      const durationMs = Date.now() - startTime;
      const bodyStr = response.toString() ?? '';
      const respHeaders = HttpExecutor.extractResponseHeaders(response.headers);
      const isSuccess = response.statusCode >= 200 && response.statusCode < 400;

      const result: ShortcutExecutionResult = {
        shortcutId: shortcut.id,
        shortcutName: shortcut.name,
        method: shortcut.method,
        resolvedUrl: finalUrl,
        statusCode: response.statusCode,
        responseHeaders: respHeaders,
        responseBody: bodyStr,
        durationMs,
        success: isSuccess,
        errorMessage: isSuccess ? '' : `HTTP ${response.statusCode}`,
        executedAt: Date.now()
      };

      await HttpExecutor.persistExecution(shortcut, result, headerRecord, requestBody ?? '', triggerSource);
      return result;
    } catch (err) {
      const durationMs = Date.now() - startTime;
      const errMsg = HttpExecutor.formatError(err);
      hilog.error(DOMAIN, TAG, 'HTTP execution failed: %{public}s', errMsg);

      const failResult: ShortcutExecutionResult = {
        shortcutId: shortcut.id,
        shortcutName: shortcut.name,
        method: shortcut.method,
        resolvedUrl: finalUrl,
        statusCode: 0,
        responseHeaders: {},
        responseBody: '',
        durationMs,
        success: false,
        errorMessage: errMsg,
        executedAt: Date.now()
      };

      await HttpExecutor.persistExecution(shortcut, failResult, headerRecord, requestBody ?? '', triggerSource);
      return failResult;
    } finally {
      session.close();
    }
  }

  private static async persistExecution(
    shortcut: ShortcutModel,
    result: ShortcutExecutionResult,
    reqHeaders: Record<string, string>,
    reqBody: string,
    triggerSource: TriggerSource
  ): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      await repo.updateShortcutLastExecution(shortcut.id, result.statusCode, result.executedAt);
      const history: ExecutionHistoryModel = {
        id: generateId('his'),
        shortcutId: shortcut.id,
        shortcutName: shortcut.name,
        method: shortcut.method,
        resolvedUrl: result.resolvedUrl,
        requestHeadersJson: JSON.stringify(reqHeaders),
        requestBody: reqBody,
        statusCode: result.statusCode,
        responseHeadersJson: JSON.stringify(result.responseHeaders),
        responseBody: result.responseBody.length > 50000
          ? result.responseBody.substring(0, 50000) + '\n... (已截断)'
          : result.responseBody,
        durationMs: result.durationMs,
        success: result.success,
        errorMessage: result.errorMessage,
        triggerSource,
        executedAt: result.executedAt
      };
      await repo.addHistory(history);
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Failed to persist execution history');
    }
  }

  static appendQueryParams(baseUrl: string, params: KeyValueItem[]): string {
    const pairs: string[] = [];
    for (const p of params) {
      if (p.enabled && p.key.trim().length > 0) {
        pairs.push(`${encodeURIComponent(p.key.trim())}=${encodeURIComponent(p.value)}`);
      }
    }
    if (pairs.length === 0) {
      return baseUrl;
    }
    const separator = baseUrl.includes('?') ? '&' : '?';
    return `${baseUrl}${separator}${pairs.join('&')}`;
  }

  static formatJsonPretty(raw: string): string {
    if (!raw || raw.trim().length === 0) {
      return '';
    }
    try {
      const parsed: Object = JSON.parse(raw);
      return JSON.stringify(parsed, null, 2);
    } catch {
      return raw;
    }
  }

  private static encodeBase64(text: string): string {
    const encoder = new util.TextEncoder();
    const bytes = encoder.encodeInto(text);
    const base64 = new util.Base64Helper();
    return base64.encodeToStringSync(bytes);
  }

  private static hasHeaderIgnoreCase(headers: Record<string, string>, target: string): boolean {
    const lower = target.toLowerCase();
    for (const key of Object.keys(headers)) {
      if (key.toLowerCase() === lower) {
        return true;
      }
    }
    return false;
  }

  private static extractResponseHeaders(headers: rcp.ResponseHeaders): Record<string, string> {
    const result: Record<string, string> = {};
    if (!headers) {
      return result;
    }
    const keys = Object.keys(headers);
    for (const key of keys) {
      const val = headers[key];
      if (typeof val === 'string') {
        result[key] = val;
      } else if (Array.isArray(val)) {
        result[key] = val.join(', ');
      }
    }
    return result;
  }

  private static formatError(err: Object): string {
    if (err instanceof Error) {
      return err.message;
    }
    try {
      const record = err as Record<string, Object>;
      if (record['message'] !== undefined) {
        return String(record['message']);
      }
      return JSON.stringify(err);
    } catch {
      return '网络请求失败，请检查网络或 URL 配置';
    }
  }
}
