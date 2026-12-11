import { VariableModel } from '../data/model/ShortcutModels';

@ComponentV2
export struct VariablePromptSheet {
  @Param @Require shortcutName: string;
  @Param @Require variables: VariableModel[];
  @Param onSubmit: (values: Record<string, string>) => void = () => {};
  @Param onCancel: () => void = () => {};

  @Local inputValues: Record<string, string> = {};

  aboutToAppear(): void {
    const initMap: Record<string, string> = {};
    for (const v of this.variables) {
      initMap[v.key] = v.value ?? '';
    }
    this.inputValues = initMap;
  }

  private updateValue(key: string, val: string): void {
    const next: Record<string, string> = {};
    const keys = Object.keys(this.inputValues);
    for (const k of keys) {
      next[k] = this.inputValues[k];
    }
    next[key] = val;
    this.inputValues = next;
  }

  build() {
    Column({ space: 14 }) {
      Column({ space: 4 }) {
        Text(`执行「${this.shortcutName}」`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text('请填写本次请求所需的动态变量参数')
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Scroll() {
        Column({ space: 14 }) {
          ForEach(this.variables, (variable: VariableModel) => {
            Column({ space: 6 }) {
              Row({ space: 6 }) {
                Text(variable.title || variable.key)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                Text(`{{${variable.key}}}`)
                  .fontSize(12)
                  .fontColor($r('app.color.brand_primary'))
              }

              if (variable.type === 'select' && variable.options.length > 0) {
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(variable.options, (opt: string) => {
                    Button(opt)
                      .type(ButtonType.Capsule)
                      .height(34)
                      .fontSize(13)
                      .margin({ right: 8, bottom: 8 })
                      .backgroundColor(
                        this.inputValues[variable.key] === opt
                          ? $r('app.color.brand_primary')
                          : $r('app.color.card_surface_subtle')
                      )
                      .fontColor(
                        this.inputValues[variable.key] === opt
                          ? Color.White
                          : $r('app.color.text_primary')
                      )
                      .onClick(() => {
                        this.updateValue(variable.key, opt);
                      })
                  }, (opt: string) => opt)
                }
              } else {
                TextInput({
                  placeholder: `请输入 ${variable.title || variable.key}`,
                  text: this.inputValues[variable.key] ?? ''
                })
                  .type(
                    variable.type === 'password'
                      ? InputType.Password
                      : variable.type === 'number'
                        ? InputType.Number
                        : InputType.Normal
                  )
                  .height(44)
                  .borderRadius(12)
                  .backgroundColor($r('app.color.card_surface_subtle'))
                  .onChange((val: string) => {
                    this.updateValue(variable.key, val);
                  })
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }, (v: VariableModel) => v.key)
        }
        .width('100%')
      }
      .layoutWeight(1)

      Row({ space: 12 }) {
        Button('取消')
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .height(44)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.onCancel();
          })

        Button('立即发送')
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .height(44)
          .backgroundColor($r('app.color.brand_primary'))
          .fontColor(Color.White)
          .onClick(() => {
            this.onSubmit(this.inputValues);
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_background'))
  }
}
