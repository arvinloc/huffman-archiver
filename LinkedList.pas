unit LinkedList;

  // Модуль реализует односвязный список для хранения пар (символ - частота).
  // Используется в архиваторе Хаффмана вместо статического массива частот.

interface

type
  // узел односвязного списка хранит один символ и его счётчик
  PFreqNode = ^TFreqNode;
  TFreqNode = record
    Symbol : Byte;        // символ (0..255)
    Freq   : Int64;       // количество вхождений в файле
    Next   : PFreqNode;   // указатель на следующий узел
  end;

  // односвязный список частот символов
  TFreqList = class
  private
    FHead  : PFreqNode;   // указатель на первый узел
    FCount : Integer;     // текущее число узлов

    // ищет узел с заданным символом, возвращает nil если не найден
    function Find(Symbol: Byte): PFreqNode;

  public
    constructor Create;
    destructor  Destroy; override;

    // добавляет новый узел в начало списка O(1)
    procedure Prepend(Symbol: Byte; Freq: Int64);

    // увеличивает счётчик символа на 1;
    // если символ отсутствует — добавляет узел
    procedure Increment(Symbol: Byte);

    // заполняет массив  данными из списка.

    procedure ExportToArray(var Freq: array of Int64);

    // освобождает все узлы и сбрасывает список
    procedure Clear;

    property Head  : PFreqNode read FHead;
    property Count : Integer   read FCount;
  end;

implementation

// TFreqList

constructor TFreqList.Create;
begin
  inherited Create;
  FHead  := nil;
  FCount := 0;
end;

destructor TFreqList.Destroy;
begin
  Clear;
  inherited Destroy;
end;

// линейный поиск по символу
function TFreqList.Find(Symbol: Byte): PFreqNode;
var
  Cur : PFreqNode;
begin
  Cur := FHead;
  while Cur <> nil do
  begin
    if Cur^.Symbol = Symbol then
    begin
      Result := Cur;
      Exit;
    end;
    Cur := Cur^.Next;
  end;
  Result := nil;
end;

// вставка в начало списка
procedure TFreqList.Prepend(Symbol: Byte; Freq: Int64);
var
  Node : PFreqNode;
begin
  New(Node);
  Node^.Symbol := Symbol;
  Node^.Freq   := Freq;
  Node^.Next   := FHead;  // новый узел указывает на бывший первый
  FHead        := Node;   // голова теперь — новый узел
  Inc(FCount);
end;

// находит ли создает затем увеличить счётчик
procedure TFreqList.Increment(Symbol: Byte);
var
  Node : PFreqNode;
begin
  Node := Find(Symbol);
  if Node <> nil then
    Inc(Node^.Freq)         // символ уже есть — просто плюс один
  else
    Prepend(Symbol, 1);     // первое вхождение символа
end;

// массив 0..255
procedure TFreqList.ExportToArray(var Freq: array of Int64);
var
  i   : Integer;
  Cur : PFreqNode;
begin
  // сначала обнуляем весь массив
  for i := 0 to 255 do
    Freq[i] := 0;

  // проходим по списку и расставляем значения
  Cur := FHead;
  while Cur <> nil do
  begin
    Freq[Cur^.Symbol] := Cur^.Freq;
    Cur := Cur^.Next;
  end;
end;

// полная очистка списка
procedure TFreqList.Clear;
var
  Cur, Nxt : PFreqNode;
begin
  Cur := FHead;
  while Cur <> nil do
  begin
    Nxt := Cur^.Next;
    Dispose(Cur);     // освобождаем память каждого узла
    Cur := Nxt;
  end;
  FHead  := nil;
  FCount := 0;
end;

end.
