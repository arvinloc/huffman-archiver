unit MinHeap;



interface

type
  // узел дерева хаффмана
  PHuffmanNode = ^THuffNode;
  THuffNode = record
    Symbol : Byte;
    Freq   : Int64;
    Left   : PHuffmanNode;
    Right  : PHuffmanNode;
  end;


  // каждый узел списка хранит один элемент кучи (PHuffmanNode)
  PHeapListNode = ^THeapListNode;
  THeapListNode = record
    Data : PHuffmanNode;   // полезная нагрузка
    Next : PHeapListNode;  // следующий узел списка
  end;

  // обертка над списком предоставляет доступ по индексу и обмен элементов
  THeapList = class
  private
    FHead  : PHeapListNode;
    FCount : Integer;

    // Возвращает указатель на i-й узел списка
    function  NodeAt(Index: Integer): PHeapListNode;
  public
    constructor Create;
    destructor  Destroy; override;

    { Добавить элемент в конец }
    procedure Append(Value: PHuffmanNode);

    { Убрать последний элемент (без освобождения полезной нагрузки) }
    procedure RemoveLast;

    { Прочитать/записать элемент по индексу }
    function  GetAt(Index: Integer): PHuffmanNode;
    procedure SetAt(Index: Integer; Value: PHuffmanNode);

    { Поменять местами элементы i и j }
    procedure Swap(i, j: Integer);

    property Count : Integer read FCount;
  end;

  // минимальная куча
  TMinHeap = class
  private
    FList : THeapList;   // хранилище  односвязный список

    procedure TrickleUp(i: Integer);
    procedure TrickleDown(i: Integer);
  public
    constructor Create(Cap: Integer);
    destructor  Destroy; override;

    procedure Push(Node: PHuffmanNode);
    function  Pop: PHuffmanNode;
    function  Count: Integer;
  end;

//  создаёт новый узел дерева Хаффмана в динамической памяти
function NewNode(Sym: Byte; Frequency: Int64;
                 L, R: PHuffmanNode): PHuffmanNode;

implementation

// THeapList

constructor THeapList.Create;
begin
  inherited Create;
  FHead  := nil;
  FCount := 0;
end;

destructor THeapList.Destroy;
var
  Cur, Nxt : PHeapListNode;
begin
  Cur := FHead;
  while Cur <> nil do
  begin
    Nxt := Cur^.Next;
    Dispose(Cur);
    Cur := Nxt;
  end;
  inherited Destroy;
end;


function THeapList.NodeAt(Index: Integer): PHeapListNode;
var
  Cur : PHeapListNode;
  k   : Integer;
begin
  Cur := FHead;
  for k := 0 to Index - 1 do
    Cur := Cur^.Next;
  Result := Cur;
end;

procedure THeapList.Append(Value: PHuffmanNode);
var
  NewN, Cur : PHeapListNode;
begin
  New(NewN);
  NewN^.Data := Value;
  NewN^.Next := nil;

  if FHead = nil then
    FHead := NewN
  else
  begin
    // идём до конца
    Cur := FHead;
    while Cur^.Next <> nil do
      Cur := Cur^.Next;
    Cur^.Next := NewN;
  end;
  Inc(FCount);
end;

procedure THeapList.RemoveLast;
var
  Cur : PHeapListNode;
begin
  if FCount = 0 then Exit;
  if FCount = 1 then
  begin
    Dispose(FHead);
    FHead  := nil;
    FCount := 0;
    Exit;
  end;
  // доходим до предпоследнего
  Cur := FHead;
  while Cur^.Next^.Next <> nil do
    Cur := Cur^.Next;
  Dispose(Cur^.Next);
  Cur^.Next := nil;
  Dec(FCount);
end;

function THeapList.GetAt(Index: Integer): PHuffmanNode;
begin
  Result := NodeAt(Index)^.Data;
end;

procedure THeapList.SetAt(Index: Integer; Value: PHuffmanNode);
begin
  NodeAt(Index)^.Data := Value;
end;

procedure THeapList.Swap(i, j: Integer);
var
  tmp : PHuffmanNode;
begin
  tmp := GetAt(i);
  SetAt(i, GetAt(j));
  SetAt(j, tmp);
end;

// TMinHeap

function NewNode(Sym: Byte; Frequency: Int64;
                 L, R: PHuffmanNode): PHuffmanNode;
begin
  New(Result);
  Result^.Symbol := Sym;
  Result^.Freq   := Frequency;
  Result^.Left   := L;
  Result^.Right  := R;
end;

constructor TMinHeap.Create(Cap: Integer);
begin
  inherited Create;
  FList := THeapList.Create;
  // Cap игнорируется — список растёт динамически, параметр сохранён
  // для совместимости с вызывающим кодом
end;

destructor TMinHeap.Destroy;
begin
  FList.Free;
  inherited Destroy;
end;

function TMinHeap.Count: Integer;
begin
  Result := FList.Count;
end;

// Восстановление снизу вверх после вставки нового элемента
procedure TMinHeap.TrickleUp(i: Integer);
var
  p : Integer;
begin
  while i > 0 do
  begin
    p := (i - 1) div 2;   // индекс родителя
    if FList.GetAt(p)^.Freq > FList.GetAt(i)^.Freq then
    begin
      FList.Swap(p, i);
      i := p;
    end
    else
      Break;
  end;
end;

// восстановление сверху вниз после извлечения корня
procedure TMinHeap.TrickleDown(i: Integer);
var
  l, r, m : Integer;
begin
  while True do
  begin
    l := i * 2 + 1;
    r := i * 2 + 2;
    m := i;

    if (l < FList.Count) and
       (FList.GetAt(l)^.Freq < FList.GetAt(m)^.Freq) then
      m := l;

    if (r < FList.Count) and
       (FList.GetAt(r)^.Freq < FList.GetAt(m)^.Freq)
       then
        m := r;

    if m = i then Break;

    FList.Swap(i, m);
    i := m;
  end;
end;

procedure TMinHeap.Push(Node: PHuffmanNode);
begin
  FList.Append(Node);            // добавляем в конец списка
  TrickleUp(FList.Count - 1);   // поднимаем на нужную позицию
end;

function TMinHeap.Pop: PHuffmanNode;
begin
  Result := FList.GetAt(0);               // сохраняем минимум (корень)
  FList.SetAt(0, FList.GetAt(FList.Count - 1)); // ставим последний на место корня
  FList.RemoveLast;                        // удаляем хвост
  if FList.Count > 0 then
    TrickleDown(0);                        // опускаем новый корень
end;

end.
