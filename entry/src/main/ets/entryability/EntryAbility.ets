import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');

    // 检查是否从流转中恢复
    if (launchParam.launchReason === AbilityConstant.LaunchReason.CONTINUATION) {
      this.restoreFromContinuation(want);
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  // ========== 自由流转相关 ==========

  // 当用户发起流转时调用，返回是否同意
  onContinue(wantParam: Record<string, Object>): AbilityConstant.OnContinueResult {
    hilog.info(DOMAIN, 'testTag', 'onContinue called');

    // 从 AppStorage 中读取游戏状态（由游戏页面维护）
    const boardSize = AppStorage.get<number>('gameBoardSize') ?? 0;
    const board = AppStorage.get<number[][]>('gameBoard');
    const moveCount = AppStorage.get<number>('gameMoveCount') ?? 0;
    const timer = AppStorage.get<number>('gameTimer') ?? 0;
    const startTime = AppStorage.get<number>('gameStartTime') ?? 0;
    const gameWon = AppStorage.get<boolean>('gameWon') ?? false;
    const gameStarted = AppStorage.get<boolean>('gameStarted') ?? false;

    if (board && boardSize > 0) {
      wantParam['boardSize'] = boardSize;
      wantParam['board'] = board;
      wantParam['moveCount'] = moveCount;
      wantParam['timer'] = timer;
      wantParam['startTime'] = startTime;
      wantParam['gameWon'] = gameWon;
      wantParam['gameStarted'] = gameStarted;
      hilog.info(DOMAIN, 'testTag', `Continuation data prepared: size=${boardSize}`);
      return AbilityConstant.OnContinueResult.AGREE;
    }
    hilog.warn(DOMAIN, 'testTag', 'No game data to continue');
    return AbilityConstant.OnContinueResult.REJECT;
  }

  // 如果应用已在后台，通过流转重新激活时调用
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', 'onNewWant called');
    if (launchParam.launchReason === AbilityConstant.LaunchReason.CONTINUATION) {
      this.restoreFromContinuation(want);
    }
    super.onNewWant(want, launchParam);
  }

  // 解析流转数据并存入 AppStorage
  private restoreFromContinuation(want: Want): void {
    const params = want.parameters;
    if (!params) return;

    const boardSize = params['boardSize'] as number;
    const board = params['board'] as number[][];
    const moveCount = params['moveCount'] as number;
    const timer = params['timer'] as number;
    const startTime = params['startTime'] as number;
    const gameWon = params['gameWon'] as boolean;
    const gameStarted = params['gameStarted'] as boolean;

    if (board && boardSize > 0) {
      AppStorage.setOrCreate('continueBoardSize', boardSize);
      AppStorage.setOrCreate('continueBoard', board);
      AppStorage.setOrCreate('continueMoveCount', moveCount);
      AppStorage.setOrCreate('continueTimer', timer);
      AppStorage.setOrCreate('continueStartTime', startTime);
      AppStorage.setOrCreate('continueGameWon', gameWon);
      AppStorage.setOrCreate('continueGameStarted', gameStarted);
      AppStorage.setOrCreate('isFromContinuation', true);
      hilog.info(DOMAIN, 'testTag', 'Continuation data restored to AppStorage');
    }
  }
}