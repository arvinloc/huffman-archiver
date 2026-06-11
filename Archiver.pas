unit Archiver;


interface

uses
  MinHeap, LinkedList, SysUtils, Dialogs;

type
  // таблица кодов Хаффмана: для каждого байта строка из 0 и 1
  TCodeTable = array[0..255] of string;

  // Статистика возвращаемая после сжатия / распаковки
  TArchiverStats = record
    SrcSize     : Int64;
    DstSize     : Int64;
    Ratio       : Double;
    ElapsedMs   : Cardinal;
    OriginalExt : string;
  end;

  // Основной класс архиватора
  TArchiver = class
  private
    // подсчёт частот байтов через TFreqList
    procedure BuildFreqTable(const FileName: string;
                             var Freq: array of Int64);

    // построение дерева Хаффмана из таблицы частот
    function  BuildTree(const Freq: array of Int64): PHuffmanNode;

    // рекурсивный обход дерева
    // назначение битовых кодов
    procedure BuildCodes(Node: PHuffmanNode; const Prefix: string;
                         var Table: TCodeTable);

    // рекурсивное освобождение памяти дерева
    procedure FreeTree(Root: PHuffmanNode);

  public
    // сжатие файла
    function CompressFile(const SrcFile, DstFile: string): TArchiverStats;

    // распаковка файла
    function DecompressFile(const SrcFile, DstFile: string): TArchiverStats;
  end;

implementation

uses
  Windows;


procedure TArchiver.BuildFreqTable(const FileName: string;
                                   var Freq: array of Int64);
var
  F    : File of Byte;
  B    : Byte;
  List : TFreqList;
begin
  List := TFreqList.Create;
  try
    AssignFile(F, FileName);
    Reset(F);
    try
      while not Eof(F) do
      begin
        Read(F, B);
        List.Increment(B);   // поиск + добавление/инкремент в список
      end;
    finally
      CloseFile(F);
    end;
    // экспортируем накопленные частоты в обычный массив для дальнейшей работы
    List.ExportToArray(Freq);
  finally
    List.Free;               // освобождаем все узлы списка
  end;
end;

// BuildTree
function TArchiver.BuildTree(const Freq: array of Int64): PHuffmanNode;
var
  Heap    : TMinHeap;
  i       : Integer;
  A, B, C : PHuffmanNode;
begin
  Heap := TMinHeap.Create(512);
  try
    for i := 0 to 255 do
      if Freq[i] > 0 then
        Heap.Push(NewNode(i, Freq[i], nil, nil));

    // случай единственного уникального символа
    if Heap.Count = 1 then
    begin
      A      := Heap.Pop;
      Result := NewNode(0, A^.Freq, A, nil);
      Exit;
    end;

    // объединяем два минимальных узла пока не останется корень
    while Heap.Count > 1 do
    begin
      A := Heap.Pop;
      B := Heap.Pop;
      C := NewNode(0, A^.Freq + B^.Freq, A, B);
      Heap.Push(C);
    end;
    Result := Heap.Pop;
  finally
    Heap.Free;
  end;
end;

// BuildCodes
procedure TArchiver.BuildCodes(Node: PHuffmanNode; const Prefix: string;
                               var Table: TCodeTable);
begin
  if Node = nil then Exit;
  if (Node^.Left = nil) and (Node^.Right = nil) then
  begin
    if Prefix = '' then Table[Node^.Symbol] := '0'
    else                Table[Node^.Symbol] := Prefix;
  end
  else
  begin
    BuildCodes(Node^.Left,  Prefix + '0', Table);
    BuildCodes(Node^.Right, Prefix + '1', Table);
  end;
end;

// FreeTree
procedure TArchiver.FreeTree(Root: PHuffmanNode);
begin
  if Root = nil then Exit;
  FreeTree(Root^.Left);
  FreeTree(Root^.Right);
  Dispose(Root);
end;

// CompressFile
function TArchiver.CompressFile(const SrcFile, DstFile: string): TArchiverStats;
var
  Freq        : array[0..255] of Int64;
  Root        : PHuffmanNode;
  Table       : TCodeTable;
  FSrc        : File of Byte;
  FDst        : File;
  B           : Byte;
  Code        : string;
  BitBuf      : Byte;
  BitLen      : Integer;
  c           : Char;
  SrcSize     : Int64;
  i           : Integer;
  LastBitsPos : Int64;
  LastBits    : Byte;
  StartTick   : Cardinal;
  Ext         : string;
  ExtLen      : Byte;
  ExtBuf      : array[0..31] of Byte;
begin
  FillChar(Result, SizeOf(Result), 0);
  StartTick := GetTickCount;

  // подсчёт частот через односвязный список
  BuildFreqTable(SrcFile, Freq);

  SrcSize := 0;
  for i := 0 to 255 do Inc(SrcSize, Freq[i]);

  if SrcSize = 0 then
  begin
    ShowMessage('Ошибка сжатия файла: файл пуст!');
    Exit;
  end;

  // сохранение расширения
  Ext    := LowerCase(ExtractFileExt(SrcFile));
  ExtLen := Length(Ext);
  FillChar(ExtBuf, SizeOf(ExtBuf), 0);
  for i := 1 to ExtLen do
    ExtBuf[i - 1] := Ord(Ext[i]);

  // построение дерева и таблицы кодов
  Root := BuildTree(Freq);
  FillChar(Table, SizeOf(Table), 0);
  BuildCodes(Root, '', Table);
  FreeTree(Root);

  // запись архива
  AssignFile(FDst, DstFile);
  Rewrite(FDst, 1);
  try
    // заголовок - длина расширения + само расширение
    BlockWrite(FDst, ExtLen, 1);
    if ExtLen > 0 then
      BlockWrite(FDst, ExtBuf[0], ExtLen);

    // оригинальный размер файла
    BlockWrite(FDst, SrcSize, SizeOf(SrcSize));

    // таблица частот (256 * 8 байт)
    for i := 0 to 255 do
      BlockWrite(FDst, Freq[i], SizeOf(Int64));

    // резерв под количество значимых бит в последнем байте
    LastBits := 0;
    BlockWrite(FDst, LastBits, 1);
    LastBitsPos := FileSize(FDst) - 1;

    BitBuf := 0;
    BitLen := 0;

    AssignFile(FSrc, SrcFile);
    Reset(FSrc);
    try
      while not Eof(FSrc) do
      begin
        Read(FSrc, B);
        Code := Table[B];
        for c in Code do
        begin
          BitBuf := BitBuf shl 1;
          if c = '1' then BitBuf := BitBuf or 1;
          Inc(BitLen);
          if BitLen = 8 then
          begin
            BlockWrite(FDst, BitBuf, 1);
            BitBuf := 0;
            BitLen := 0;
          end;
        end;
      end;
    finally
      CloseFile(FSrc);
    end;

    // дозаполнить последний байт нулями если нужно
    if BitLen > 0 then
    begin
      BitBuf   := BitBuf shl (8 - BitLen);
      BlockWrite(FDst, BitBuf, 1);
      LastBits := BitLen;
    end
    else
      LastBits := 8;

    Seek(FDst, LastBitsPos);
    BlockWrite(FDst, LastBits, 1);

    // статистика
    Result.SrcSize     := SrcSize;
    Result.DstSize     := FileSize(FDst);
    Result.ElapsedMs   := GetTickCount - StartTick;
    Result.OriginalExt := Ext;
    if SrcSize > 0 then
      Result.Ratio := (1.0 - Result.DstSize / SrcSize) * 100.0
    else
      Result.Ratio := 0;

  finally
    CloseFile(FDst);
  end;
end;

// DecompressFile
function TArchiver.DecompressFile(const SrcFile, DstFile: string): TArchiverStats;
var
  Freq      : array[0..255] of Int64;
  Root, Node: PHuffmanNode;
  FSrc, FDst: File;
  B         : Byte;
  SrcSize   : Int64;
  Written   : Int64;
  LastBits  : Byte;
  i, Bit    : Integer;
  DataSize  : Int64;
  StartTick : Cardinal;
  ExtLen    : Byte;
  ExtBuf    : array[0..31] of Byte;
  Ext       : string;
  ArcSize   : Int64;
begin
  FillChar(Result, SizeOf(Result), 0);
  StartTick := GetTickCount;

  AssignFile(FSrc, SrcFile);
  Reset(FSrc, 1);
  try
    ArcSize := FileSize(FSrc);

    // чтение расширения
    BlockRead(FSrc, ExtLen, 1);
    FillChar(ExtBuf, SizeOf(ExtBuf), 0);
    if ExtLen > 0 then
      BlockRead(FSrc, ExtBuf[0], ExtLen);
    Ext := '';
    for i := 0 to ExtLen - 1 do
      Ext := Ext + Chr(ExtBuf[i]);

    // оригинальный размер
    BlockRead(FSrc, SrcSize, SizeOf(SrcSize));

    // таблица частот  восстановление дерева
    for i := 0 to 255 do
      BlockRead(FSrc, Freq[i], SizeOf(Int64));
    BlockRead(FSrc, LastBits, 1);

    Root := BuildTree(Freq);

    AssignFile(FDst, DstFile);
    Rewrite(FDst, 1);
    try
      DataSize := ArcSize - (1 + ExtLen + SizeOf(SrcSize) +
                             256 * SizeOf(Int64) + 1);
      Written  := 0;
      Node     := Root;
      i        := 0;

      while i < DataSize do
      begin
        BlockRead(FSrc, B, 1);
        Inc(i);

        if i = DataSize then Bit := LastBits
        else                 Bit := 8;

        while Bit > 0 do
        begin
          Dec(Bit);
          if (B and (1 shl Bit)) <> 0 then Node := Node^.Right
          else                              Node := Node^.Left;

          if (Node^.Left = nil) and (Node^.Right = nil) then
          begin
            if Written < SrcSize then
            begin
              BlockWrite(FDst, Node^.Symbol, 1);
              Inc(Written);
            end;
            Node := Root;
            if Written >= SrcSize then Break;
          end;
        end;

        if Written >= SrcSize then Break;
      end;

      Result.SrcSize     := ArcSize;
      Result.DstSize     := Written;
      Result.ElapsedMs   := GetTickCount - StartTick;
      Result.OriginalExt := Ext;
      Result.Ratio       := 0;

    finally
      CloseFile(FDst);
    end;

    FreeTree(Root);
  finally
    CloseFile(FSrc);
  end;
end;

end.
