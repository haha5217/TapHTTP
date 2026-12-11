import { ShortcutModel, WidgetBindingModel } from '../data/model/ShortcutModels';
import { AppStore } from '../viewmodel/AppStore';
import { ShortcutIcon } from '../components/ShortcutIcon';

@ComponentV2
export struct SettingsTab {
  @Param @Require store: AppStore;
  @Param onOpenCurlImport: () => void = () => {};
  @Local sheetOpen: boolean = false;
  @Local sheetKind: string = '';
  @Local importJsonText: string = '';
  @Local activeBinding: WidgetBindingModel | null = null;
  @Local selectedBindingIds: string[] = [];

  @Monitor('store.widgetConfigRevision')
  onPendingWidgetConfig(): void {
    const targetId = this.store.pendingWidgetFormId;
    if (targetId.length === 0) {
      return;
    }
    this.store.pendingWidgetFormId = '';
    this.store.refreshAll().then(() => {
      const found = this.store.widgetBindings.find((b: WidgetBindingModel) => b.formId === targetId);
      if (found !== undefined) {
        this.openWidgetBinding(found);
      } else if (this.store.widgetBindings.length > 0) {
        this.openWidgetBinding(this.store.widgetBindings[0]);
      }
    });
  }

  aboutToAppear(): void {
    this.store.refreshAll().then(() => {
      if (this.store.pendingWidgetFormId.length > 0) {
        this.onPendingWidgetConfig();
      }
    });
  }

  private openWidgetBinding(binding: WidgetBindingModel): void {
    this.activeBinding = binding;
    this.selectedBindingIds = [...binding.shortcutIds];
    this.sheetKind = 'widget';
    this.sheetOpen = true;
  }

  private openImportJson(): void {
    this.importJsonText = '';
    this.sheetKind = 'json';
    this.sheetOpen = true;
  }

  private getMaxSlots(_dimension: string): number {
    return 1;
  }

  private toggleShortcutSelection(shortcutId: string): void {
    if (this.activeBinding === null) {
      return;
    }
    const maxSlots = this.getMaxSlots(this.activeBinding.dimension);
    if (this.selectedBindingIds.includes(shortcutId)) {
      this.selectedBindingIds = this.selectedBindingIds.filter((id: string) => id !== shortcutId);
    } else {
      if (maxSlots === 1) {
        this.selectedBindingIds = [shortcutId];
      } else if (this.selectedBindingIds.length < maxSlots) {
        this.selectedBindingIds = [...this.selectedBindingIds, shortcutId];
      } else {
        this.store.showToast(`最多绑定 ${maxSlots} 个`);
      }
    }
  }

  private getActiveMiniBindings(): WidgetBindingModel[] {
    return this.store.widgetBindings.filter((b: WidgetBindingModel) => b.dimension === '1*2');
  }

  private getBindingDisplayName(binding: WidgetBindingModel): string {
    if (binding.shortcutIds.length > 0) {
      const target = this.store.shortcuts.find((s: ShortcutModel) => s.id === binding.shortcutIds[0]);
      if (target !== undefined) {
        return target.name;
      }
    }
    return '未绑定快捷方式';
  }

  private async saveWidgetBinding(): Promise<void> {
    if (this.activeBinding === null) {
      return;
    }
    const updated: WidgetBindingModel = {
      formId: this.activeBinding.formId,
      formName: this.activeBinding.formName,
      dimension: this.activeBinding.dimension,
      shortcutIds: [...this.selectedBindingIds],
      updatedAt: Date.now()
    };
    await this.store.updateWidgetBinding(updated);
    this.sheetOpen = false;
    this.store.showToast('已更新');
  }

  private async handleImportJson(): Promise<void> {
    if (this.importJsonText.trim().length === 0) {
      this.store.showToast('请粘贴 JSON');
      return;
    }
    try {
      const summary = await this.store.importBackupJson(this.importJsonText);
      this.sheetOpen = false;
      this.importJsonText = '';
      this.store.showToast(summary);
    } catch {
      this.store.showToast('JSON 格式有误');
    }
  }

  @Builder
  unifiedSettingsSheet() {
    if (this.sheetKind === 'json') {
      Column({ space: 14 }) {
        Text('导入 JSON')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')

        TextArea({ placeholder: '粘贴 JSON 内容...', text: this.importJsonText })
          .height(200)
          .fontSize(12)
          .fontFamily('monospace')
          .borderRadius(14)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.importJsonText = val;
          })

        Row({ space: 12 }) {
          Button('取消')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.sheetOpen = false;
            })
          Button('导入')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.brand_primary'))
            .fontColor(Color.White)
            .onClick(() => {
              this.handleImportJson();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
    } else if (this.sheetKind === 'widget') {
      Column({ space: 12 }) {
        Text(`桌面卡片 (${this.activeBinding?.dimension ?? ''})`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')

        List({ space: 8 }) {
          ForEach(this.store.shortcuts, (sc: ShortcutModel) => {
            ListItem() {
              Row({ space: 10 }) {
                ShortcutIcon({ iconValue: sc.iconSymbol, bgColor: sc.iconColor, badgeSize: 34 })
                Column({ space: 2 }) {
                  Text(sc.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.text_primary'))
                  Text(`${sc.method} · ${sc.url}`)
                    .fontSize(11)
                    .fontColor($r('app.color.text_secondary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Checkbox()
                  .select(this.selectedBindingIds.includes(sc.id))
                  .hitTestBehavior(HitTestMode.None)
              }
              .width('100%')
              .padding(10)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .borderRadius(14)
              .onClick(() => {
                this.toggleShortcutSelection(sc.id);
              })
            }
          }, (sc: ShortcutModel) => sc.id)
        }
        .layoutWeight(1)
        .width('100%')

        Row({ space: 12 }) {
          Button('取消')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.sheetOpen = false;
            })
          Button('保存')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.brand_primary'))
            .fontColor(Color.White)
            .onClick(() => {
              this.saveWidgetBinding();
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

  build() {
    Column({ space: 12 }) {
      Row() {
        Text('设置')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .height(56)
      .alignItems(VerticalAlign.Center)
      .padding({ left: 16, right: 16 })

      Scroll() {
        Column({ space: 14 }) {

        // 仅当桌面存在 1×2 卡片时展示绑定切换项，无多余空白卡片
        if (this.getActiveMiniBindings().length > 0) {
          Column({ space: 10 }) {
            Text('桌面卡片')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')

            ForEach(this.getActiveMiniBindings(), (binding: WidgetBindingModel, idx: number) => {
              Row() {
                Text(this.getBindingDisplayName(binding))
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)

                Button('切换')
                  .type(ButtonType.Capsule)
                  .height(30)
                  .fontSize(12)
                  .backgroundColor($r('app.color.brand_primary_soft'))
                  .fontColor($r('app.color.brand_primary'))
                  .onClick(() => {
                    this.openWidgetBinding(binding);
                  })
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })

              if (idx < this.getActiveMiniBindings().length - 1) {
                Divider().color($r('app.color.divider_color'))
              }
            }, (b: WidgetBindingModel) => `${b.formId}_${b.updatedAt}`)
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(20)
        }

        // 导入与导出
        Column({ space: 10 }) {
          Row() {
            Text('从 cURL 导入')
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .fontColor([$r('app.color.text_tertiary')])
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            this.onOpenCurlImport();
          })

          Divider().color($r('app.color.divider_color'))

          Row() {
            Text('导入 JSON')
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .fontColor([$r('app.color.text_tertiary')])
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            this.openImportJson();
          })

          Divider().color($r('app.color.divider_color'))

          Row() {
            Text('导出 JSON')
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .fontColor([$r('app.color.text_tertiary')])
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            const json = this.store.exportBackupJson();
            this.store.copyText(json, '已复制 JSON');
          })
        }
        .width('100%')
        .padding(16)
        .backgroundColor($r('app.color.card_background'))
        .borderRadius(20)

        // 版本
        Row() {
          Text('版本')
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Text('1.0.0')
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .padding(16)
        .backgroundColor($r('app.color.card_background'))
        .borderRadius(20)
      }
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .align(Alignment.TopStart)
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .bindSheet($$this.sheetOpen, this.unifiedSettingsSheet(), {
      height: this.sheetKind === 'widget' ? SheetSize.MEDIUM : SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: $r('app.color.card_background'),
      onDisappear: () => {
        this.sheetOpen = false;
      }
    })
  }
}
