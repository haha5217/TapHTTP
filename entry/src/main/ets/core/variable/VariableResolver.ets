import { KeyValueItem, ShortcutModel, VariableModel } from '../../data/model/ShortcutModels';

const PLACEHOLDER_REGEX = /\{\{\s*([a-zA-Z0-9_\-\u4e00-\u9fa5]+)\s*\}\}/g;

export interface ResolvedShortcutPayload {
  url: string;
  queryParams: KeyValueItem[];
  headers: KeyValueItem[];
  body: string;
  authUsername: string;
  authPassword: string;
  authToken: string;
}

export class VariableResolver {
  static extractVariableKeys(shortcut: ShortcutModel): string[] {
    const keys: Set<string> = new Set();
    const scan = (text: string): void => {
      if (!text) {
        return;
      }
      const regex = new RegExp(PLACEHOLDER_REGEX.source, 'g');
      let match: RegExpExecArray | null = regex.exec(text);
      while (match !== null) {
        if (match[1]) {
          keys.add(match[1]);
        }
        match = regex.exec(text);
      }
    };

    scan(shortcut.url);
    scan(shortcut.body);
    scan(shortcut.authUsername);
    scan(shortcut.authPassword);
    scan(shortcut.authToken);
    for (const q of shortcut.queryParams) {
      if (q.enabled) {
        scan(q.key);
        scan(q.value);
      }
    }
    for (const h of shortcut.headers) {
      if (h.enabled) {
        scan(h.key);
        scan(h.value);
      }
    }
    return Array.from(keys);
  }

  static getInteractiveVariables(
    shortcut: ShortcutModel,
    allVariables: VariableModel[],
    presetValues?: Record<string, string>
  ): VariableModel[] {
    const referencedKeys = VariableResolver.extractVariableKeys(shortcut);
    if (referencedKeys.length === 0) {
      return [];
    }
    const varMap: Map<string, VariableModel> = new Map();
    for (const v of allVariables) {
      varMap.set(v.key, v);
    }

    const interactive: VariableModel[] = [];
    for (const key of referencedKeys) {
      if (presetValues !== undefined && presetValues[key] !== undefined) {
        continue;
      }
      const found = varMap.get(key);
      if (found === undefined) {
        // 未预先定义的占位符默认按运行时文本输入处理
        interactive.push({
          id: `temp_${key}`,
          key,
          title: key,
          type: 'text',
          value: '',
          options: [],
          rememberValue: false,
          updatedAt: Date.now()
        });
      } else if (found.type !== 'constant' && found.type !== 'timestamp') {
        interactive.push(found);
      }
    }
    return interactive;
  }

  static buildValueMap(
    allVariables: VariableModel[],
    runtimeOverrides?: Record<string, string>
  ): Record<string, string> {
    const map: Record<string, string> = {};
    for (const v of allVariables) {
      if (v.type === 'timestamp') {
        map[v.key] = Math.floor(Date.now() / 1000).toString();
      } else {
        map[v.key] = v.value;
      }
    }
    if (runtimeOverrides !== undefined) {
      const overrideKeys = Object.keys(runtimeOverrides);
      for (const k of overrideKeys) {
        map[k] = runtimeOverrides[k];
      }
    }
    return map;
  }

  static interpolate(template: string, values: Record<string, string>): string {
    if (!template) {
      return '';
    }
    return template.replace(PLACEHOLDER_REGEX, (fullMatch: string, key: string): string => {
      if (values[key] !== undefined) {
        return values[key];
      }
      return fullMatch;
    });
  }

  static resolveShortcut(
    shortcut: ShortcutModel,
    allVariables: VariableModel[],
    runtimeOverrides?: Record<string, string>
  ): ResolvedShortcutPayload {
    const values = VariableResolver.buildValueMap(allVariables, runtimeOverrides);
    const resolvedQuery: KeyValueItem[] = [];
    for (const q of shortcut.queryParams) {
      resolvedQuery.push({
        key: VariableResolver.interpolate(q.key, values),
        value: VariableResolver.interpolate(q.value, values),
        enabled: q.enabled
      });
    }
    const resolvedHeaders: KeyValueItem[] = [];
    for (const h of shortcut.headers) {
      resolvedHeaders.push({
        key: VariableResolver.interpolate(h.key, values),
        value: VariableResolver.interpolate(h.value, values),
        enabled: h.enabled
      });
    }
    return {
      url: VariableResolver.interpolate(shortcut.url, values).trim(),
      queryParams: resolvedQuery,
      headers: resolvedHeaders,
      body: VariableResolver.interpolate(shortcut.body, values),
      authUsername: VariableResolver.interpolate(shortcut.authUsername, values),
      authPassword: VariableResolver.interpolate(shortcut.authPassword, values),
      authToken: VariableResolver.interpolate(shortcut.authToken, values)
    };
  }
}
