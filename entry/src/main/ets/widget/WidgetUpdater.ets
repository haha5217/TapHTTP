import { formBindingData, formProvider } from '@kit.FormKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  ShortcutExecutionResult,
  ShortcutModel,
  WidgetBindingModel,
  getGradientEndColor
} from '../data/model/ShortcutModels';
import { AppRepository } from '../data/repository/AppRepository';

const DOMAIN = 0x0004;
const TAG = 'WidgetUpdater';

export interface WidgetShortcutItem {
  id: string;
  name: string;
  color: string;
  iconType: string;
  iconKey: string;
}

export class WidgetUpdater {
  static async buildFormData(binding: WidgetBindingModel): Promise<Record<string, Object>> {
    const repo = AppRepository.getInstance();
    const allShortcuts = await repo.getShortcuts();
    const map: Map<string, ShortcutModel> = new Map();
    for (const sc of allShortcuts) {
      map.set(sc.id, sc);
    }

    const items: WidgetShortcutItem[] = [];
    const formImages: Record<string, number> = {};
    const openedFds: number[] = [];

    for (const id of binding.shortcutIds) {
      const sc = map.get(id);
      if (sc !== undefined) {
        let iconType = 'lucide';
        let iconKey = 'lucide/zap.svg';

        if (sc.iconSymbol.startsWith('lucide:')) {
          const name = sc.iconSymbol.substring('lucide:'.length);
          iconType = 'lucide';
          iconKey = `lucide/${name}.svg`;
        } else if (sc.iconSymbol.startsWith('custom:file://')) {
          const filePath = sc.iconSymbol.substring('custom:file://'.length);
          try {
            const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
            const memKey = `img_${sc.id}`;
            formImages[memKey] = file.fd;
            openedFds.push(file.fd);
            iconType = filePath.toLowerCase().endsWith('.svg') ? 'memory_svg' : 'memory';
            iconKey = `memory://${memKey}`;
          } catch {
            iconType = 'lucide';
            iconKey = 'lucide/zap.svg';
          }
        } else if (sc.iconSymbol.startsWith('sys.symbol.')) {
          iconType = 'symbol';
          iconKey = sc.iconSymbol;
        }

        items.push({
          id: sc.id,
          name: sc.name,
          color: sc.iconColor,
          iconType,
          iconKey
        });
      }
    }

    const primary: WidgetShortcutItem = items.length > 0
      ? items[0]
      : {
        id: '',
        name: '未绑定',
        color: '#2D6CDF',
        iconType: 'lucide',
        iconKey: 'lucide/zap.svg'
      };

    const data: Record<string, Object> = {
      'formId': binding.formId,
      'primaryId': primary.id,
      'primaryName': primary.name,
      'primaryColor': primary.color,
      'primaryColorEnd': getGradientEndColor(primary.color),
      'primaryIconType': primary.iconType,
      'primaryIconKey': primary.iconKey,
      'feedbackState': 'idle',
      'items': items
    };
    if (openedFds.length > 0) {
      data['formImages'] = formImages;
    }
    return data;
  }

  static async refreshWidgetById(
    formId: string,
    _runningShortcutId: string = '',
    _latestResult?: ShortcutExecutionResult
  ): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      const binding = await repo.getWidgetBinding(formId);
      if (binding === null) {
        return;
      }
      const data = await WidgetUpdater.buildFormData(binding);
      const bindingData = formBindingData.createFormBindingData(data);
      await formProvider.updateForm(formId, bindingData);
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Failed to update widget %{public}s', formId);
    }
  }

  static async refreshAllWidgets(): Promise<void> {
    try {
      const repo = AppRepository.getInstance();
      const bindings = await repo.getWidgetBindings();
      for (const b of bindings) {
        await WidgetUpdater.refreshWidgetById(b.formId);
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Failed to refresh all widgets');
    }
  }

  static async pushFeedbackState(formId: string, state: 'idle' | 'sending' | 'success' | 'error'): Promise<void> {
    try {
      const bindingData = formBindingData.createFormBindingData({
        'feedbackState': state
      });
      await formProvider.updateForm(formId, bindingData);
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Failed to push feedback state %{public}s', state);
    }
  }

  static async setShortcutRunningOnWidgets(_shortcutId: string, _running: boolean): Promise<void> {
    // 由 onFormEvent 控制极简图标位反馈
  }

  static async refreshWidgetsForShortcut(_shortcutId: string, _result: ShortcutExecutionResult): Promise<void> {
    // 极简卡片不在桌面展示结果反馈
  }
}
