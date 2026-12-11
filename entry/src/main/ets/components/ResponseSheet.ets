import { HttpExecutor } from '../core/network/HttpExecutor';
import { ShortcutExecutionResult, getMethodColor } from '../data/model/ShortcutModels';

@ComponentV2
export struct ResponseSheet {
  @Param @Require result: ShortcutExecutionResult;
  @Param onCopy: (text: string) => void = () => {};
  @Param onClose: () => void = () => {};
  @Local activeTab: number = 0;

  private getFormattedBody(): string {
    if (!this.result.responseBody) {
      return this.result.errorMessage || '(无响应体内容)';
    }
    return HttpExecutor.formatJsonPretty(this.result.responseBody);
  }

  private getHeaderEntries(): Array<[string, string]> {
    const entries: Array<[string, string]> = [];
    const keys = Object.keys(this.result.responseHeaders);
    for (const k of keys) {
      entries.push([k, this.result.responseHeaders[k]]);
    }
    return entries;
  }

  build() {
    Column({ space: 12 }) {
      // 顶部标题与状态徽标
      Row({ space: 10 }) {
        Column({ space: 4 }) {
          Text(this.result.shortcutName)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Row({ space: 8 }) {
            Text(this.result.method)
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .backgroundColor(getMethodColor(this.result.method))
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .borderRadius(6)

            Text(this.result.statusCode > 0 ? `HTTP ${this.result.statusCode}` : '网络错误')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.result.success ? $r('app.color.status_success') : $r('app.color.status_error'))

            Text(`${this.result.durationMs} ms`)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('复制')
          .type(ButtonType.Capsule)
          .height(34)
          .fontSize(13)
          .backgroundColor($r('app.color.brand_primary_soft'))
          .fontColor($r('app.color.brand_primary'))
          .onClick(() => {
            this.onCopy(this.getFormattedBody());
          })
      }
      .width('100%')

      // URL 卡片
      Text(this.result.resolvedUrl)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
        .padding(10)
        .backgroundColor($r('app.color.card_surface_subtle'))
        .borderRadius(12)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      // 响应体 / 响应头切换胶囊
      Row({ space: 8 }) {
        Button('响应体')
          .type(ButtonType.Capsule)
          .height(32)
          .fontSize(13)
          .layoutWeight(1)
          .backgroundColor(this.activeTab === 0 ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle'))
          .fontColor(this.activeTab === 0 ? Color.White : $r('app.color.text_primary'))
          .onClick(() => {
            this.activeTab = 0;
          })

        Button(`响应头 (${this.getHeaderEntries().length})`)
          .type(ButtonType.Capsule)
          .height(32)
          .fontSize(13)
          .layoutWeight(1)
          .backgroundColor(this.activeTab === 1 ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle'))
          .fontColor(this.activeTab === 1 ? Color.White : $r('app.color.text_primary'))
          .onClick(() => {
            this.activeTab = 1;
          })
      }
      .width('100%')

      // 内容区
      Scroll() {
        if (this.activeTab === 0) {
          Text(this.getFormattedBody())
            .fontSize(13)
            .fontColor($r('app.color.text_primary'))
            .fontFamily('monospace')
            .width('100%')
            .copyOption(CopyOptions.LocalDevice)
        } else {
          Column({ space: 8 }) {
            if (this.getHeaderEntries().length === 0) {
              Text('无响应头信息')
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .padding(16)
            } else {
              ForEach(this.getHeaderEntries(), (item: [string, string]) => {
                Column({ space: 2 }) {
                  Text(item[0])
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.brand_primary'))
                  Text(item[1])
                    .fontSize(12)
                    .fontColor($r('app.color.text_primary'))
                    .copyOption(CopyOptions.LocalDevice)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ bottom: 8 })
                .border({ width: { bottom: 0.5 }, color: $r('app.color.divider_color') })
              }, (item: [string, string]) => item[0])
            }
          }
          .width('100%')
        }
      }
      .layoutWeight(1)
      .width('100%')
      .padding(12)
      .backgroundColor($r('app.color.card_surface_subtle'))
      .borderRadius(16)
      .align(Alignment.TopStart)

      Button('关闭')
        .type(ButtonType.Capsule)
        .width('100%')
        .height(44)
        .backgroundColor($r('app.color.brand_primary'))
        .fontColor(Color.White)
        .onClick(() => {
          this.onClose();
        })
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_background'))
  }
}
