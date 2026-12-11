import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  ShortcutExecutionResult,
  ShortcutModel,
  TriggerSource
} from '../../data/model/ShortcutModels';
import { AppRepository } from '../../data/repository/AppRepository';
import { HttpExecutor } from '../network/HttpExecutor';
import { VariableResolver } from '../variable/VariableResolver';
import { WidgetUpdater } from '../../widget/WidgetUpdater';

const DOMAIN = 0x0006;
const TAG = 'QuickTriggerRouter';

export interface QuickTriggerResponse {
  handled: boolean;
  needsForegroundPrompt: boolean;
  shortcutId: string;
  message: string;
  result?: ShortcutExecutionResult;
}

/**
 * 统一外部快捷入口路由器：
 * 负责收口 桌面万能卡片(call)、小艺 Intents Kit、长按菜单、系统分享，
 * 以及未来华为若开放控制中心快捷开关 Extension 时的统一调度。
 */
export class QuickTriggerRouter {
  static async triggerBackgroundById(
    context: common.Context | undefined,
    shortcutId: string,
    source: TriggerSource,
    presetVariables?: Record<string, string>
  ): Promise<QuickTriggerResponse> {
    const repo = AppRepository.getInstance();
    await repo.init(context);
    const shortcut = await repo.getShortcutById(shortcutId);
    if (shortcut === null) {
      return {
        handled: false,
        needsForegroundPrompt: false,
        shortcutId,
        message: '未找到对应的快捷方式'
      };
    }
    return QuickTriggerRouter.executeBackground(shortcut, source, presetVariables);
  }

  static async triggerBackgroundByName(
    context: common.Context | undefined,
    shortcutName: string,
    source: TriggerSource,
    presetVariables?: Record<string, string>
  ): Promise<QuickTriggerResponse> {
    const repo = AppRepository.getInstance();
    await repo.init(context);
    const shortcut = await repo.findShortcutByName(shortcutName);
    if (shortcut === null) {
      return {
        handled: false,
        needsForegroundPrompt: false,
        shortcutId: '',
        message: `未找到名为「${shortcutName}」的快捷方式`
      };
    }
    return QuickTriggerRouter.executeBackground(shortcut, source, presetVariables);
  }

  private static async executeBackground(
    shortcut: ShortcutModel,
    source: TriggerSource,
    presetVariables?: Record<string, string>
  ): Promise<QuickTriggerResponse> {
    const repo = AppRepository.getInstance();
    const variables = await repo.getVariables();
    const interactive = VariableResolver.getInteractiveVariables(shortcut, variables, presetVariables);

    // 若缺少交互式变量，且不是带预设值的小艺/分享调用，则提示需要前台输入
    if (interactive.length > 0) {
      hilog.info(DOMAIN, TAG, 'Shortcut %{public}s requires interactive input', shortcut.id);
      return {
        handled: false,
        needsForegroundPrompt: true,
        shortcutId: shortcut.id,
        message: '该快捷方式需要输入动态变量'
      };
    }

    await WidgetUpdater.setShortcutRunningOnWidgets(shortcut.id, true);
    const result = await HttpExecutor.execute(shortcut, variables, source, presetVariables);
    await WidgetUpdater.refreshWidgetsForShortcut(shortcut.id, result);

    return {
      handled: true,
      needsForegroundPrompt: false,
      shortcutId: shortcut.id,
      message: result.success
        ? `${shortcut.name} 执行成功 (HTTP ${result.statusCode})`
        : `${shortcut.name} 执行失败: ${result.errorMessage}`,
      result
    };
  }
}
