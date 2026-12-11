import { insightIntent, InsightIntentExecutor } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { QuickTriggerRouter } from '../core/trigger/QuickTriggerRouter';
import { AppStore } from '../viewmodel/AppStore';
import { AppRepository } from '../data/repository/AppRepository';

const DOMAIN = 0x0007;
const TAG = 'ShortcutIntentExecutor';

/**
 * 鸿蒙 Intents Kit 意图执行器：
 * 供小艺快捷指令、智慧场景、语音及全局搜索直接调用 TriggerHttpShortcut 意图。
 */
export default class ShortcutIntentExecutor extends InsightIntentExecutor {
  async onExecuteInUIAbilityBackgroundMode(
    name: string,
    param: Record<string, Object>
  ): Promise<insightIntent.ExecuteResult> {
    hilog.info(DOMAIN, TAG, 'Xiaoyi background intent: %{public}s', name);
    if (name !== 'TriggerHttpShortcut') {
      return { code: 404, result: { message: 'Unsupported intent' } };
    }

    const shortcutId = param['shortcutId'] !== undefined ? String(param['shortcutId']) : '';
    const shortcutName = param['shortcutName'] !== undefined ? String(param['shortcutName']) : '';
    const presetVars = this.extractPresetVariables(param);

    const response = shortcutId.length > 0
      ? await QuickTriggerRouter.triggerBackgroundById(undefined, shortcutId, 'xiaoyi', presetVars)
      : await QuickTriggerRouter.triggerBackgroundByName(undefined, shortcutName, 'xiaoyi', presetVars);

    return {
      code: response.handled ? 0 : 1,
      result: {
        message: response.message,
        statusCode: response.result?.statusCode ?? 0,
        responseBody: response.result?.responseBody ?? ''
      }
    };
  }

  async onExecuteInUIAbilityForegroundMode(
    name: string,
    param: Record<string, Object>,
    pageLoader: window.WindowStage
  ): Promise<insightIntent.ExecuteResult> {
    hilog.info(DOMAIN, TAG, 'Xiaoyi foreground intent: %{public}s', name);
    await pageLoader.loadContent('pages/Index');
    const repo = AppRepository.getInstance();
    await repo.init();
    const store = AppStore.getInstance();
    await store.refreshAll();

    const shortcutId = param['shortcutId'] !== undefined ? String(param['shortcutId']) : '';
    const shortcutName = param['shortcutName'] !== undefined ? String(param['shortcutName']) : '';
    const presetVars = this.extractPresetVariables(param);

    const target = shortcutId.length > 0
      ? await repo.getShortcutById(shortcutId)
      : (shortcutName.length > 0 ? await repo.findShortcutByName(shortcutName) : null);

    if (target !== null) {
      await store.triggerShortcut(target, 'xiaoyi', presetVars);
      return {
        code: 0,
        result: { message: `已触发 ${target.name}` }
      };
    }

    return {
      code: 404,
      result: { message: '未找到指定快捷方式' }
    };
  }

  private extractPresetVariables(param: Record<string, Object>): Record<string, string> | undefined {
    const rawVars = param['variables'];
    if (rawVars !== undefined && typeof rawVars === 'object') {
      const rec = rawVars as Record<string, Object>;
      const result: Record<string, string> = {};
      for (const k of Object.keys(rec)) {
        result[k] = String(rec[k]);
      }
      return result;
    }
    return undefined;
  }
}
