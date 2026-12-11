import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppRepository } from '../data/repository/AppRepository';
import { AppStore } from '../viewmodel/AppStore';
import { QuickTriggerRouter } from '../core/trigger/QuickTriggerRouter';
import { createEmptyShortcut } from '../data/model/ShortcutModels';

const DOMAIN = 0x0008;
const TAG = 'EntryAbility';

class CallAckParcelable implements rpc.Parcelable {
  marshalling(_dataOut: rpc.MessageSequence): boolean {
    return true;
  }
  unmarshalling(_dataIn: rpc.MessageSequence): boolean {
    return true;
  }
}

export default class EntryAbility extends UIAbility {
  private pendingWant: Want | null = null;

  onCreate(want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onCreate');
    this.pendingWant = want;
    this.registerWidgetCallListener();
    this.initRepository();
  }

  onForeground(): void {
    this.initRepository();
  }

  onNewWant(want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onNewWant');
    this.handleIncomingWant(want);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onWindowStageCreate');
    this.initRepository().then(() => {
      windowStage.loadContent('pages/Index', (err) => {
        if (err.code) {
          hilog.error(DOMAIN, TAG, 'Failed to load Index page: %{public}s', JSON.stringify(err));
          return;
        }
        if (this.pendingWant !== null) {
          this.handleIncomingWant(this.pendingWant);
          this.pendingWant = null;
        }
      });
    });
  }

  private async initRepository(): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.init(this.context);
    await AppStore.getInstance().refreshAll();
  }

  /**
   * 监听来自桌面万能卡片 postCardAction({ action: 'call' }) 的静默触发事件，
   * 无需拉起主界面即可后台发送 HTTP 请求并回显状态到卡片。
   */
  private registerWidgetCallListener(): void {
    try {
      this.callee.on('triggerShortcut', (data: rpc.MessageSequence): rpc.Parcelable => {
        try {
          const rawStr = data.readString();
          const params = JSON.parse(rawStr) as Record<string, Object>;
          const shortcutId = params['shortcutId'] !== undefined ? String(params['shortcutId']) : '';
          if (shortcutId.length > 0) {
            QuickTriggerRouter.triggerBackgroundById(this.context, shortcutId, 'widget').then((resp) => {
              if (resp.needsForegroundPrompt) {
                // 包含交互式变量时，由用户点击卡片或自动拉起前台弹窗输入
                hilog.info(DOMAIN, TAG, 'Widget shortcut %{public}s needs variable prompt', shortcutId);
              }
            });
          }
        } catch (e) {
          hilog.error(DOMAIN, TAG, 'Failed to parse widget call payload');
        }
        return new CallAckParcelable();
      });
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Failed to register callee listener');
    }
  }

  private async handleIncomingWant(want: Want): Promise<void> {
    const params = want.parameters;
    if (!params) {
      return;
    }
    const store = AppStore.getInstance();
    await store.refreshAll();

    const quickAction = params['quickAction'] !== undefined ? String(params['quickAction']) : '';
    if (quickAction === 'new_shortcut') {
      store.activeTabIndex = 0;
      const catId = store.categories.length > 0 ? store.categories[0].id : 'cat_default';
      store.editingShortcut = createEmptyShortcut(catId);
      store.showEditorSheet = true;
      store.sheetRevision++;
      return;
    }
    if (quickAction === 'import_curl') {
      store.activeTabIndex = 0;
      store.showCurlImportSheet = true;
      store.sheetRevision++;
      return;
    }
    if (quickAction === 'open_history') {
      store.activeTabIndex = 1;
      return;
    }
    if (quickAction === 'open_widget_settings') {
      store.activeTabIndex = 2;
      const formId = params['formId'] !== undefined ? String(params['formId']) : '';
      if (formId.length > 0) {
        store.pendingWidgetFormId = formId;
        store.widgetConfigRevision++;
      }
      return;
    }

    const triggerShortcutId = params['triggerShortcutId'] !== undefined ? String(params['triggerShortcutId']) : '';
    if (triggerShortcutId.length > 0) {
      const repo = AppRepository.getInstance();
      const target = await repo.getShortcutById(triggerShortcutId);
      if (target !== null) {
        await store.triggerShortcut(target, 'widget');
      }
      return;
    }

    // 处理系统分享传入的文本
    const sharedText = params['ohos.extra.param.key.shareAbstract'] !== undefined
      ? String(params['ohos.extra.param.key.shareAbstract'])
      : (params['text'] !== undefined ? String(params['text']) : '');
    if (sharedText.length > 0) {
      store.sharedIncomingText = sharedText;
      store.showToast('已接收分享文本，可点击任意快捷方式传入');
    }
  }
}
