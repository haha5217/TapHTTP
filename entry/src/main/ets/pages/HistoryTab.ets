import {
  ExecutionHistoryModel,
  ShortcutExecutionResult,
  TriggerSource,
  getMethodColor
} from '../data/model/ShortcutModels';
import { AppStore } from '../viewmodel/AppStore';

@ComponentV2
export struct HistoryTab {
  @Param @Require store: AppStore;

  private formatSource(source: TriggerSource): string {
    switch (source) {
      case 'widget':
        return '桌面卡片';
      case 'xiaoyi':
        return '小艺';
      case 'shortcut':
        return '长按菜单';
      case 'share':
        return '系统分享';
      default:
        return '应用内';
    }
  }

  private formatTime(ts: number): string {
    const date = new Date(ts);
    const pad = (n: number): string => (n < 10 ? `0${n}` : `${n}`);
    return `${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
  }

  private openDetail(entry: ExecutionHistoryModel): void {
    let headers: Record<string, string> = {};
    try {
      headers = JSON.parse(entry.responseHeadersJson) as Record<string, string>;
    } catch {
      headers = {};
    }
    const res: ShortcutExecutionResult = {
      shortcutId: entry.shortcutId,
      shortcutName: entry.shortcutName,
      method: entry.method,
      resolvedUrl: entry.resolvedUrl,
      statusCode: entry.statusCode,
      responseHeaders: headers,
      responseBody: entry.responseBody,
      durationMs: entry.durationMs,
      success: entry.success,
      errorMessage: entry.errorMessage,
      executedAt: entry.executedAt
    };
    this.store.activeResponse = res;
    this.store.showResponseSheet = true;
    this.store.sheetRevision++;
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Text('历史')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)

        if (this.store.history.length > 0) {
          Button('清空')
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .backgroundColor('#1AE84026')
            .fontColor($r('app.color.status_error'))
            .onClick(() => {
              this.store.clearHistory();
            })
        }
      }
      .width('100%')
      .height(56)
      .alignItems(VerticalAlign.Center)
      .padding({ left: 16, right: 16 })

      if (this.store.history.length === 0) {
        Column({ space: 10 }) {
          SymbolGlyph($r('sys.symbol.clock'))
            .fontSize(42)
            .fontColor([$r('app.color.text_tertiary')])
          Text('暂无执行记录')
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 10 }) {
          ForEach(this.store.history, (entry: ExecutionHistoryModel) => {
            ListItem() {
              Column({ space: 8 }) {
                Row({ space: 8 }) {
                  Text(entry.method)
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                    .backgroundColor(getMethodColor(entry.method))
                    .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                    .borderRadius(6)

                  Text(entry.shortcutName)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })

                  Text(entry.statusCode > 0 ? `${entry.statusCode}` : 'ERR')
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(entry.success ? $r('app.color.status_success') : $r('app.color.status_error'))
                }
                .width('100%')

                Text(entry.resolvedUrl)
                  .fontSize(12)
                  .fontColor($r('app.color.text_secondary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')

                Row({ space: 8 }) {
                  Text(this.formatSource(entry.triggerSource))
                    .fontSize(11)
                    .fontColor($r('app.color.brand_primary'))
                    .backgroundColor($r('app.color.brand_primary_soft'))
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .borderRadius(6)

                  Text(`${entry.durationMs} ms`)
                    .fontSize(11)
                    .fontColor($r('app.color.text_tertiary'))

                  Blank()

                  Text(this.formatTime(entry.executedAt))
                    .fontSize(11)
                    .fontColor($r('app.color.text_tertiary'))
                }
                .width('100%')
              }
              .width('100%')
              .padding(14)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(18)
              .onClick(() => {
                this.openDetail(entry);
              })
            }
          }, (entry: ExecutionHistoryModel) => entry.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }
}
