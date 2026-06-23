// entry/src/main/ets/pages/Index.ets
import { promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';

const BASE_SHUFFLE_MOVES = 200;

interface Position {
  row: number;
  col: number;
}

function getInitialBoard(size: number): number[][] {
  let board: number[][] = [];
  let counter = 1;
  for (let i = 0; i < size; i++) {
    board[i] = [];
    for (let j = 0; j < size; j++) {
      board[i][j] = (i === size - 1 && j === size - 1) ? 0 : counter++;
    }
  }
  return board;
}

function copyBoard(source: number[][]): number[][] {
  return source.map(row => [...row]);
}

@Entry
@Component
struct HuarongGame {
  @State boardSize: number = 4;
  @State board: number[][] = getInitialBoard(4);
  @State gameWon: boolean = false;
  @State moveCount: number = 0;
  @State startTime: number = 0;
  @State timer: number = 0;
  private timerId: number = -1;
  @State clickedRow: number = -1;
  @State clickedCol: number = -1;
  @State refreshKey: number = 0;
  @State gameStarted: boolean = false;
  @State containerWidth: number = 0;
  @State containerHeight: number = 0;

  // ---------- 自由流转同步方法 ----------
  syncGameStateToAppStorage(): void {
    AppStorage.setOrCreate('gameBoardSize', this.boardSize);
    AppStorage.setOrCreate('gameBoard', this.board);
    AppStorage.setOrCreate('gameMoveCount', this.moveCount);
    AppStorage.setOrCreate('gameTimer', this.timer);
    AppStorage.setOrCreate('gameStartTime', this.startTime);
    AppStorage.setOrCreate('gameWon', this.gameWon);
    AppStorage.setOrCreate('gameStarted', this.gameStarted);
  }

  aboutToAppear(): void {
    // 检测是否从自由流转恢复
    const isFromContinuation = AppStorage.get<boolean>('isFromContinuation');
    if (isFromContinuation) {
      // 使用 ?? 提供默认值，防止 undefined
      const boardSize = AppStorage.get<number>('continueBoardSize') ?? 0;
      const board = AppStorage.get<number[][]>('continueBoard');
      const moveCount = AppStorage.get<number>('continueMoveCount') ?? 0;
      const timer = AppStorage.get<number>('continueTimer') ?? 0;
      const startTime = AppStorage.get<number>('continueStartTime') ?? 0;
      const gameWon = AppStorage.get<boolean>('continueGameWon') ?? false;
      const gameStarted = AppStorage.get<boolean>('continueGameStarted') ?? false;

      // 检查 board 是否有效
      if (board && board.length > 0 && boardSize > 0) {
        // 恢复状态
        this.boardSize = boardSize;
        this.board = board;
        this.moveCount = moveCount;
        this.timer = timer;
        this.startTime = startTime;
        this.gameWon = gameWon;
        this.gameStarted = gameStarted;

        // 如果游戏已开始且未胜利，重新启动计时器
        if (this.gameStarted && !this.gameWon && this.startTime > 0) {
          if (this.timerId !== -1) clearInterval(this.timerId);
          this.timerId = setInterval(() => {
            this.timer = Math.floor((Date.now() - this.startTime) / 1000);
          }, 1000);
        }

        // 强制刷新UI
        this.refreshKey++;

        // 清理恢复标志
        AppStorage.delete('isFromContinuation');
        AppStorage.delete('continueBoardSize');
        AppStorage.delete('continueBoard');
        AppStorage.delete('continueMoveCount');
        AppStorage.delete('continueTimer');
        AppStorage.delete('continueStartTime');
        AppStorage.delete('continueGameWon');
        AppStorage.delete('continueGameStarted');

        // 同步当前状态到AppStorage（供后续流转使用）
        this.syncGameStateToAppStorage();
        return;
      }
    }

    // 没有流转数据，正常开始新游戏
    this.startNewGame();

    // 监听窗口大小变化（适配横竖屏），使用 try-catch 捕获异常
    try {
      window.getLastWindow(getContext(this)).then((win) => {
        win.on('windowSizeChange', () => {
          this.containerWidth = 0;
          this.containerHeight = 0;
        });
      }).catch((err: Error) => {
        console.error('Failed to get window for size change listener', err);
      });
    } catch (err) {
      console.error('Failed to set window size change listener', err);
    }
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) clearInterval(this.timerId);
  }

  setBoardSize(size: number): void {
    if (size === this.boardSize) return;
    this.boardSize = size;
    this.startNewGame();
  }

  findEmptyPosition(board: number[][]): Position {
    const size = board.length;
    for (let i = 0; i < size; i++) {
      for (let j = 0; j < size; j++) {
        if (board[i][j] === 0) return { row: i, col: j };
      }
    }
    return { row: -1, col: -1 };
  }

  getMovableNeighbors(row: number, col: number, board: number[][]): Position[] {
    const neighbors: Position[] = [];
    const dirs = [[-1,0],[1,0],[0,-1],[0,1]];
    const size = board.length;
    for (const d of dirs) {
      const nr = row + d[0], nc = col + d[1];
      if (nr>=0 && nr<size && nc>=0 && nc<size && board[nr][nc]!==0)
        neighbors.push({ row: nr, col: nc });
    }
    return neighbors;
  }

  startNewGame(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    let newBoard = getInitialBoard(this.boardSize);
    let emptyPos = this.findEmptyPosition(newBoard);
    const shuffleMoves = BASE_SHUFFLE_MOVES * (this.boardSize / 3);
    for (let i = 0; i < shuffleMoves; i++) {
      const neighbors = this.getMovableNeighbors(emptyPos.row, emptyPos.col, newBoard);
      if (neighbors.length > 0) {
        const rand = neighbors[Math.floor(Math.random() * neighbors.length)];
        newBoard[emptyPos.row][emptyPos.col] = newBoard[rand.row][rand.col];
        newBoard[rand.row][rand.col] = 0;
        emptyPos = rand;
      }
    }
    this.board = newBoard;
    this.gameWon = false;
    this.moveCount = 0;
    this.refreshKey++;
    this.gameStarted = false;
    this.startTime = 0;
    this.timer = 0;
    this.clickedRow = -1;
    this.clickedCol = -1;

    // 同步新游戏状态到AppStorage
    this.syncGameStateToAppStorage();
  }

  tryMove(row: number, col: number): void {
    if (this.gameWon) return;
    const empty = this.findEmptyPosition(this.board);
    if (Math.abs(empty.row - row) + Math.abs(empty.col - col) !== 1) return;

    if (!this.gameStarted) {
      this.gameStarted = true;
      this.startTime = Date.now();
      this.timerId = setInterval(() => {
        this.timer = Math.floor((Date.now() - this.startTime) / 1000);
      }, 1000);
    }

    let newBoard = copyBoard(this.board);
    newBoard[empty.row][empty.col] = newBoard[row][col];
    newBoard[row][col] = 0;
    this.board = newBoard;
    this.moveCount++;
    this.refreshKey++;

    // 同步状态（每次移动后）
    this.syncGameStateToAppStorage();

    if (this.checkWin(this.board)) {
      this.gameWon = true;
      if (this.timerId !== -1) clearInterval(this.timerId);
      // 胜利后同步一次
      this.syncGameStateToAppStorage();
      promptAction.showDialog({
        title: '胜利',
        message: `步数:${this.moveCount} 用时:${this.timer}秒`,
        buttons: [{ text: '再玩一局', color: '#007DFF' }]
      }).then(() => this.startNewGame()).catch(() => this.startNewGame());
    }
  }

  checkWin(board: number[][]): boolean {
    const size = board.length;
    let expected = 1;
    for (let i = 0; i < size; i++)
      for (let j = 0; j < size; j++)
        if (i===size-1 && j===size-1) return board[i][j]===0;
        else if (board[i][j] !== expected++) return false;
    return false;
  }

  onGridClick(row: number, col: number): void {
    if (this.gameWon || this.board[row][col]===0) return;
    this.clickedRow = row; this.clickedCol = col;
    setTimeout(() => { this.clickedRow = -1; this.clickedCol = -1; }, 100);
    this.tryMove(row, col);
  }

  // ---------- 自适应尺寸相关 ----------
  private getBoardPadding(): number {
    if (this.boardSize >= 7) return 12;
    return 20;
  }

  private getCellMargin(): number {
    if (this.boardSize >= 7) return 2;
    return 4;
  }

  getCellSize(): number {
    if (this.containerWidth === 0 || this.containerHeight === 0) return 70;
    const boardPadding = this.getBoardPadding();
    const cellMargin = this.getCellMargin();
    // 横向可用空间
    const widthAvailable = this.containerWidth - boardPadding * 2;
    let cellByWidth = (widthAvailable - (this.boardSize - 1) * cellMargin * 2) / this.boardSize;
    // 纵向可用空间
    const heightAvailable = this.containerHeight;
    let cellByHeight = (heightAvailable - (this.boardSize - 1) * cellMargin * 2) / this.boardSize;
    let cell = Math.min(cellByWidth, cellByHeight);
    if (cell < 30) cell = 30;
    return cell;
  }

  getFontSize(): number {
    return Math.max(14, this.getCellSize() * 0.35);
  }

  getCellText(row: number, col: number): string {
    const v = this.board[row][col];
    return v === 0 ? '' : v.toString();
  }
  getCellBg(row: number, col: number): string {
    return this.board[row][col] === 0 ? '#F0F0F0' : '#007DFF';
  }
  getCellColor(row: number, col: number): string {
    return this.board[row][col] === 0 ? '#FF9800' : '#FFFFFF';
  }
  getCellScale(row: number, col: number): number {
    return (this.clickedRow === row && this.clickedCol === col) ? 0.9 : 1;
  }

  @Builder
  Cell(row: number, col: number) {
    Text(this.getCellText(row, col))
      .width(this.getCellSize())
      .height(this.getCellSize())
      .backgroundColor(this.getCellBg(row, col))
      .fontColor(this.getCellColor(row, col))
      .fontSize(this.getFontSize())
      .fontWeight(FontWeight.Bold)
      .textAlign(TextAlign.Center)
      .borderRadius(12)
      .margin(this.getCellMargin())
      .scale({
        x: this.getCellScale(row, col),
        y: this.getCellScale(row, col)
      })
      .animation({ duration: 100, curve: Curve.EaseInOut })
      .onClick(() => {
        if (!this.gameWon && this.board[row][col] !== 0) this.onGridClick(row, col);
      })
  }

  build() {
    Column() {
      // 顶部信息栏
      Row() {
        Text(`步数: ${this.moveCount}`).fontSize(24).layoutWeight(1).textAlign(TextAlign.Center)
        Text(`用时: ${this.timer} s`).fontSize(24).layoutWeight(1).textAlign(TextAlign.Center)
        Button('重置').fontSize(20).layoutWeight(1).height(40).backgroundColor('#FF9800')
          .onClick(() => this.startNewGame())
      }
      .width('100%').padding(12).justifyContent(FlexAlign.SpaceEvenly)

      // 难度选择
      Row() {
        Text(`难度：${this.boardSize}x${this.boardSize}`).fontSize(18).margin({ right: 10 })
        Slider({
          value: this.boardSize,
          min: 2,
          max: 8,
          step: 1
        })
          .layoutWeight(1)
          .onChange((val: number) => {
            this.setBoardSize(val);
          })
        Text('2-8').fontSize(14).margin({ left: 10 })
      }
      .width('90%').padding(8).justifyContent(FlexAlign.Center)

      // 棋盘容器
      Column() {
        if (this.boardSize === 2) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); }.justifyContent(FlexAlign.Center)
          }
        } else if (this.boardSize === 3) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); }.justifyContent(FlexAlign.Center)
          }
        } else if (this.boardSize === 4) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); this.Cell(0,3); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); this.Cell(1,3); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); this.Cell(2,3); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(3,0); this.Cell(3,1); this.Cell(3,2); this.Cell(3,3); }.justifyContent(FlexAlign.Center)
          }
        } else if (this.boardSize === 5) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); this.Cell(0,3); this.Cell(0,4); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); this.Cell(1,3); this.Cell(1,4); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); this.Cell(2,3); this.Cell(2,4); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(3,0); this.Cell(3,1); this.Cell(3,2); this.Cell(3,3); this.Cell(3,4); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(4,0); this.Cell(4,1); this.Cell(4,2); this.Cell(4,3); this.Cell(4,4); }.justifyContent(FlexAlign.Center)
          }
        } else if (this.boardSize === 6) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); this.Cell(0,3); this.Cell(0,4); this.Cell(0,5); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); this.Cell(1,3); this.Cell(1,4); this.Cell(1,5); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); this.Cell(2,3); this.Cell(2,4); this.Cell(2,5); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(3,0); this.Cell(3,1); this.Cell(3,2); this.Cell(3,3); this.Cell(3,4); this.Cell(3,5); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(4,0); this.Cell(4,1); this.Cell(4,2); this.Cell(4,3); this.Cell(4,4); this.Cell(4,5); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(5,0); this.Cell(5,1); this.Cell(5,2); this.Cell(5,3); this.Cell(5,4); this.Cell(5,5); }.justifyContent(FlexAlign.Center)
          }
        } else if (this.boardSize === 7) {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); this.Cell(0,3); this.Cell(0,4); this.Cell(0,5); this.Cell(0,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); this.Cell(1,3); this.Cell(1,4); this.Cell(1,5); this.Cell(1,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); this.Cell(2,3); this.Cell(2,4); this.Cell(2,5); this.Cell(2,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(3,0); this.Cell(3,1); this.Cell(3,2); this.Cell(3,3); this.Cell(3,4); this.Cell(3,5); this.Cell(3,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(4,0); this.Cell(4,1); this.Cell(4,2); this.Cell(4,3); this.Cell(4,4); this.Cell(4,5); this.Cell(4,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(5,0); this.Cell(5,1); this.Cell(5,2); this.Cell(5,3); this.Cell(5,4); this.Cell(5,5); this.Cell(5,6); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(6,0); this.Cell(6,1); this.Cell(6,2); this.Cell(6,3); this.Cell(6,4); this.Cell(6,5); this.Cell(6,6); }.justifyContent(FlexAlign.Center)
          }
        } else {
          Column() {
            Row() { this.Cell(0,0); this.Cell(0,1); this.Cell(0,2); this.Cell(0,3); this.Cell(0,4); this.Cell(0,5); this.Cell(0,6); this.Cell(0,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(1,0); this.Cell(1,1); this.Cell(1,2); this.Cell(1,3); this.Cell(1,4); this.Cell(1,5); this.Cell(1,6); this.Cell(1,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(2,0); this.Cell(2,1); this.Cell(2,2); this.Cell(2,3); this.Cell(2,4); this.Cell(2,5); this.Cell(2,6); this.Cell(2,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(3,0); this.Cell(3,1); this.Cell(3,2); this.Cell(3,3); this.Cell(3,4); this.Cell(3,5); this.Cell(3,6); this.Cell(3,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(4,0); this.Cell(4,1); this.Cell(4,2); this.Cell(4,3); this.Cell(4,4); this.Cell(4,5); this.Cell(4,6); this.Cell(4,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(5,0); this.Cell(5,1); this.Cell(5,2); this.Cell(5,3); this.Cell(5,4); this.Cell(5,5); this.Cell(5,6); this.Cell(5,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(6,0); this.Cell(6,1); this.Cell(6,2); this.Cell(6,3); this.Cell(6,4); this.Cell(6,5); this.Cell(6,6); this.Cell(6,7); }.justifyContent(FlexAlign.Center)
            Row() { this.Cell(7,0); this.Cell(7,1); this.Cell(7,2); this.Cell(7,3); this.Cell(7,4); this.Cell(7,5); this.Cell(7,6); this.Cell(7,7); }.justifyContent(FlexAlign.Center)
          }
        }
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#FAFAFA')
      .borderRadius(20)
      .padding(this.getBoardPadding())
      .key(this.refreshKey.toString())
      .margin({ top: 10, bottom: 10 })
      .alignItems(HorizontalAlign.Center)
      .onAreaChange((_: Area, newArea: Area) => {
        if (newArea.width && Math.abs(this.containerWidth - (newArea.width as number)) > 1) {
          this.containerWidth = newArea.width as number;
        }
        if (newArea.height && Math.abs(this.containerHeight - (newArea.height as number)) > 1) {
          this.containerHeight = newArea.height as number;
        }
      })
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#F5F5F5')
  }
}