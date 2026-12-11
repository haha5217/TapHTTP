import { VariableModel, VariableType, generateId } from '../data/model/ShortcutModels';
import { AppStore } from '../viewmodel/AppStore';

@ComponentV2
export struct VariablesTab {
  @Param @Require store: AppStore;
  @Local showEditSheet: boolean = false;
  @Local editingId: string = '';
  @Local varKey: string = '';
  @Local varTitle: string = '';
  @Local varType: VariableType = 'text';
  @Local varValue: string = '';
  @Local varOptionsText: string = '';
  @Local rememberValue: boolean = true;

  private openCreate(): void {
    this.editingId = generateId('var');
    this.varKey = '';
    this.varTitle = '';
    this.varType = 'text';
    this.varValue = '';
    this.varOptionsText = '';
    this.rememberValue = true;
    this.showEditSheet = true;
  }

  private openEdit(v: VariableModel): void {
    this.editingId = v.id;
    this.varKey = v.key;
    this.varTitle = v.title;
    this.varType = v.type;
    this.varValue = v.value;
    this.varOptionsText = v.options.join(', ');
    this.rememberValue = v.rememberValue;
    this.showEditSheet = true;
  }

  private async saveCurrent(): Promise<void> {
    const cleanKey = this.varKey.trim();
    if (cleanKey.length === 0) {
      this.store.showToast('请输入变量名');
      return;
    }
    const opts = this.varOptionsText
      .split(/[,，\n]/)
      .map((s: string) => s.trim())
      .filter((s: string) => s.length > 0);
    await this.store.saveVariable({
      id: this.editingId,
      key: cleanKey,
      title: this.varTitle.trim() || cleanKey,
      type: this.varType,
      value: this.varValue,
      options: opts,
      rememberValue: this.rememberValue,
      updatedAt: Date.now()
    });
    this.showEditSheet = false;
  }

  private getTypeLabel(t: VariableType): string {
    switch (t) {
      case 'constant':
        return '静态常量';
      case 'text':
        return '运行时文本';
      case 'password':
        return '运行时密码';
      case 'number':
        return '运行时数字';
      case 'select':
        return '单选列表';
      case 'date':
        return '日期输入';
      case 'timestamp':
        return '当前时间戳';
    }
  }

  @Builder
  variableEditorSheet() {
    Column({ space: 14 }) {
      Text('配置动态变量')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')

      TextInput({ placeholder: '变量标识（如 token、message）', text: this.varKey })
        .height(44)
        .borderRadius(12)
        .backgroundColor($r('app.color.card_surface_subtle'))
        .onChange((val: string) => {
          this.varKey = val;
        })

      TextInput({ placeholder: '显示标题（弹窗提示名）', text: this.varTitle })
        .height(44)
        .borderRadius(12)
        .backgroundColor($r('app.color.card_surface_subtle'))
        .onChange((val: string) => {
          this.varTitle = val;
        })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(['constant', 'text', 'password', 'number', 'select', 'timestamp'] as VariableType[], (t: VariableType) => {
          Button(this.getTypeLabel(t))
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .margin({ right: 8, bottom: 8 })
            .backgroundColor(
              this.varType === t ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle')
            )
            .fontColor(this.varType === t ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.varType = t;
            })
        }, (t: VariableType) => t)
      }

      if (this.varType !== 'timestamp') {
        TextInput({ placeholder: '默认值 / 常量值', text: this.varValue })
          .type(this.varType === 'password' ? InputType.Password : InputType.Normal)
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.varValue = val;
          })
      }

      if (this.varType === 'select') {
        TextInput({ placeholder: '候选项（用逗号分隔，例如：开, 关, 切换）', text: this.varOptionsText })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.varOptionsText = val;
          })
      }

      Row() {
        Text('记住上次输入的值')
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.rememberValue })
          .onChange((isOn: boolean) => {
            this.rememberValue = isOn;
          })
      }
      .width('100%')

      Row({ space: 12 }) {
        Button('取消')
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .height(44)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .fontColor($r('app.color.text_primary'))
          .onClick(() => {
            this.showEditSheet = false;
          })
        Button('保存变量')
          .type(ButtonType.Capsule)
          .layoutWeight(1)
          .height(44)
          .backgroundColor($r('app.color.brand_primary'))
          .fontColor(Color.White)
          .onClick(() => {
            this.saveCurrent();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_background'))
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 2 }) {
          Text('动态变量')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
          Text('在 URL、Headers、Body 中使用 {{变量名}} 动态替换')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('+ 新建')
          .type(ButtonType.Capsule)
          .height(34)
          .fontSize(13)
          .backgroundColor($r('app.color.brand_primary'))
          .fontColor(Color.White)
          .onClick(() => {
            this.openCreate();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14 })

      if (this.store.variables.length === 0) {
        Column({ space: 10 }) {
          SymbolGlyph($r('sys.symbol.slider_horizontal_2'))
            .fontSize(42)
            .fontColor([$r('app.color.text_tertiary')])
          Text('暂无动态变量')
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
          Text('点击右上角新建常量或运行时输入变量')
            .fontSize(12)
            .fontColor($r('app.color.text_tertiary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 10 }) {
          ForEach(this.store.variables, (v: VariableModel) => {
            ListItem() {
              Row({ space: 12 }) {
                Column({ space: 4 }) {
                  Row({ space: 8 }) {
                    Text(v.title)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                    Text(`{{${v.key}}}`)
                      .fontSize(12)
                      .fontColor($r('app.color.brand_primary'))
                      .backgroundColor($r('app.color.brand_primary_soft'))
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      .borderRadius(8)
                  }
                  Text(`${this.getTypeLabel(v.type)} · ${v.type === 'password' ? '••••••' : (v.value || '未设默认值')}`)
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('删除')
                  .type(ButtonType.Capsule)
                  .height(30)
                  .fontSize(12)
                  .backgroundColor('#1AE84026')
                  .fontColor($r('app.color.status_error'))
                  .onClick(() => {
                    this.store.deleteVariable(v.id);
                  })
              }
              .width('100%')
              .padding(14)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(18)
              .onClick(() => {
                this.openEdit(v);
              })
            }
          }, (v: VariableModel) => v.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .bindSheet($$this.showEditSheet, this.variableEditorSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      backgroundColor: $r('app.color.card_background')
    })
  }
}
