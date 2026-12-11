const miniStorage = new LocalStorage();

@Entry(miniStorage)
@Component
struct MiniShortcutCard {
  @LocalStorageProp('primaryId') primaryId: string = '';
  @LocalStorageProp('primaryName') primaryName: string = '轻触';
  @LocalStorageProp('primaryColor') primaryColor: string = '#2D6CDF';
  @LocalStorageProp('primaryColorEnd') primaryColorEnd: string = '#1D4BB8';
  @LocalStorageProp('primaryIconType') primaryIconType: string = 'lucide';
  @LocalStorageProp('primaryIconKey') primaryIconKey: string = 'lucide/zap.svg';
  @LocalStorageProp('feedbackState') feedbackState: string = 'idle';

  private getBadgeStartColor(): string {
    if (this.feedbackState === 'success') {
      return '#2E9B6F';
    }
    if (this.feedbackState === 'error') {
      return '#D96B52';
    }
    return this.primaryColor;
  }

  private getBadgeEndColor(): string {
    if (this.feedbackState === 'success') {
      return '#1F7A55';
    }
    if (this.feedbackState === 'error') {
      return '#B54D37';
    }
    return this.primaryColorEnd;
  }

  build() {
    Row({ space: 12 }) {
      // 原生鸿蒙卡片标准：左侧圆角图标徽标（点击后显示微转圈 -> 绿✓/红× -> 1.5s自动恢复）
      Stack() {
        if (this.feedbackState === 'sending') {
          LoadingProgress()
            .width(22)
            .height(22)
            .color(Color.White)
        } else if (this.feedbackState === 'success') {
          Image($rawfile('lucide/check.svg'))
            .width(21)
            .height(21)
            .objectFit(ImageFit.Contain)
        } else if (this.feedbackState === 'error') {
          Image($rawfile('lucide/x.svg'))
            .width(21)
            .height(21)
            .objectFit(ImageFit.Contain)
        } else if (this.primaryIconType === 'memory_svg') {
          Image(this.primaryIconKey)
            .width(21)
            .height(21)
            .objectFit(ImageFit.Contain)
        } else if (this.primaryIconType === 'memory') {
          Image(this.primaryIconKey)
            .width(38)
            .height(38)
            .objectFit(ImageFit.Cover)
            .borderRadius(11)
        } else if (this.primaryIconType === 'symbol') {
          SymbolGlyph($r(this.primaryIconKey))
            .fontSize(20)
            .fontColor([Color.White])
        } else {
          Image($rawfile(this.primaryIconKey || 'lucide/zap.svg'))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
        }
      }
      .width(38)
      .height(38)
      .borderRadius(11)
      .linearGradient({
        angle: 135,
        colors: [[this.getBadgeStartColor(), 0.0], [this.getBadgeEndColor(), 1.0]]
      })
      .alignContent(Alignment.Center)

      // 原生鸿蒙系统文字层级，支持 1-2 行自适应折行
      Text(this.primaryName)
        .fontSize(14)
        .lineHeight(19)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .backgroundColor($r('app.color.card_background'))
    .stateStyles({
      normal: {
        .scale({ x: 1.0, y: 1.0 })
        .opacity(1.0)
      },
      pressed: {
        .scale({ x: 0.96, y: 0.96 })
        .opacity(0.86)
      }
    })
    .animation({ duration: 120, curve: Curve.EaseOut })
    .onClick(() => {
      postCardAction(this, {
        action: 'message',
        params: {
          shortcutId: this.primaryId
        }
      });
    })
  }
}
