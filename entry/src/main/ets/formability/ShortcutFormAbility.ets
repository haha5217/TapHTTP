import { formBindingData, FormExtensionAbility, formInfo } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { vibrator } from '@kit.SensorServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppRepository } from '../data/repository/AppRepository';
import { HttpExecutor } from '../core/network/HttpExecutor';
import { WidgetUpdater } from '../widget/WidgetUpdater';

const DOMAIN = 0x0005;
const TAG = 'ShortcutFormAbility';

export default class ShortcutFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId = String(want.parameters?.[formInfo.FormParam.IDENTITY_KEY] ?? '');
    const formName = String(want.parameters?.[formInfo.FormParam.NAME_KEY] ?? 'mini_shortcut_1x2');
    const dimension = '1*2';

    hilog.info(DOMAIN, TAG, 'onAddForm: %{public}s', formId);
    this.initAndPopulateWidget(formId, formName, dimension);

    const initialData: Record<string, Object> = {
      'formId': formId,
      'primaryId': '',
      'primaryName': '轻触',
      'primaryColor': '#2D6CDF',
      'primaryColorEnd': '#1D4BB8',
      'primaryIconType': 'lucide',
      'primaryIconKey': 'lucide/zap.svg',
      'feedbackState': 'idle',
      'items': []
    };
    return formBindingData.createFormBindingData(initialData);
  }

  onUpdateForm(formId: string): void {
    this.refreshExistingWidget(formId);
  }

  onFormEvent(formId: string, message: string): void {
    hilog.info(DOMAIN, TAG, 'onFormEvent: %{public}s msg=%{public}s', formId, message);
    this.handleWidgetTap(formId, message);
  }

  onRemoveForm(formId: string): void {
    this.removeBinding(formId);
  }

  private triggerHaptic(): void {
    try {
      vibrator.startVibration(
        { type: 'preset', effectId: 'haptic.effect.soft', count: 1 },
        { id: 0, usage: 'touch' }
      );
    } catch {
      // Haptic optional on emulator
    }
  }

  private async handleWidgetTap(formId: string, message: string): Promise<void> {
    this.triggerHaptic();
    await WidgetUpdater.pushFeedbackState(formId, 'sending');

    try {
      const repo = AppRepository.getInstance();
      await repo.init(this.context);

      let shortcutId = '';
      try {
        const parsed = JSON.parse(message) as Record<string, Object>;
        if (parsed['shortcutId'] !== undefined) {
          shortcutId = String(parsed['shortcutId']);
        }
      } catch {
        // Ignore parse error, fallback to binding
      }

      if (shortcutId.length === 0) {
        const binding = await repo.getWidgetBinding(formId);
        if (binding !== null && binding.shortcutIds.length > 0) {
          shortcutId = binding.shortcutIds[0];
        }
      }

      let shortcut = shortcutId.length > 0 ? await repo.getShortcutById(shortcutId) : null;
      if (shortcut === null) {
        const all = await repo.getShortcuts();
        if (all.length > 0) {
          shortcut = all[0];
        }
      }

      if (shortcut === null) {
        await WidgetUpdater.pushFeedbackState(formId, 'error');
        setTimeout(() => {
          WidgetUpdater.pushFeedbackState(formId, 'idle');
        }, 1500);
        return;
      }

      const variables = await repo.getVariables();
      const result = await HttpExecutor.execute(shortcut, variables, 'widget');
      await WidgetUpdater.pushFeedbackState(formId, result.success ? 'success' : 'error');

      setTimeout(() => {
        WidgetUpdater.pushFeedbackState(formId, 'idle');
      }, 1500);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'handleWidgetTap failed');
      await WidgetUpdater.pushFeedbackState(formId, 'error');
      setTimeout(() => {
        WidgetUpdater.pushFeedbackState(formId, 'idle');
      }, 1500);
    }
  }

  private async initAndPopulateWidget(formId: string, formName: string, dimension: string): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      await repo.init(this.context);
      let binding = await repo.getWidgetBinding(formId);
      if (binding === null) {
        const shortcuts = await repo.getShortcuts();
        const defaultIds = shortcuts.length > 0 ? [shortcuts[0].id] : [];
        binding = {
          formId,
          formName,
          dimension,
          shortcutIds: defaultIds,
          updatedAt: Date.now()
        };
        await repo.saveWidgetBinding(binding);
      }
      await WidgetUpdater.refreshWidgetById(formId);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'initAndPopulateWidget failed');
    }
  }

  private async refreshExistingWidget(formId: string): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      await repo.init(this.context);
      await WidgetUpdater.refreshWidgetById(formId);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'refreshExistingWidget failed');
    }
  }

  private async removeBinding(formId: string): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      await repo.init(this.context);
      await repo.deleteWidgetBinding(formId);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'removeBinding failed');
    }
  }
}
