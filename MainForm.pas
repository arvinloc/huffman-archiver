unit MainForm;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Archiver;

type
  TForm1 = class(TForm)
    EditPath            : TEdit;       // Поле для отображения пути к выбранному файлу
    BtnBrowse           : TButton;     // Кнопка выбора файла через диалог открытия
    BtnCompress         : TButton;     // Кнопка запуска сжатия
    BtnDecompress       : TButton;     // Кнопка запуска распаковки
    Browse              : TOpenDialog; // Стандартный диалог выбора файла
    SaveAfterCompress   : TSaveDialog; // Диалог сохранения архива после сжатия
    SaveAfterDecompress : TSaveDialog; // Диалог сохранения файла после распаковки
    procedure BtnBrowseClick(Sender: TObject);
    procedure BtnCompressClick(Sender: TObject);
    procedure BtnDecompressClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    // Экземпляр архиватора
    FArchiver : TArchiver;
    // Чтение расширения
    function  ReadExtFromArchive(const ArchiveFile: string): string;
    // Показ статистики после сжатия
    procedure ShowCompressStats(const Stats: TArchiverStats;
                                const SrcFile: string);
    // Показ статистики после распаковки
    procedure ShowDecompressStats(const Stats: TArchiverStats;
                                  const SrcFile: string);
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

// функиця для отображения размера файла
function FormatBytes(Bytes: Int64): string;
begin
  if Bytes < 1024 then
    Result := IntToStr(Bytes) + ' байт'
  else if Bytes < 1024 * 1024 then
    Result := FormatFloat('0.00', Bytes / 1024) + ' КБ'
  else
    Result := FormatFloat('0.00', Bytes / (1024 * 1024)) + ' МБ';
end;

// считывание заголовка для формирования расширения
function TForm1.ReadExtFromArchive(const ArchiveFile: string): string;
var
  F      : File;
  ExtLen : Byte;
  ExtBuf : array[0..31] of Byte;
  i      : Integer;
begin
  Result := '';
  AssignFile(F, ArchiveFile);
  Reset(F, 1);
  try
    // чтение строки расширения
    BlockRead(F, ExtLen, 1);
    FillChar(ExtBuf, SizeOf(ExtBuf), 0);
    if ExtLen > 0 then
      BlockRead(F, ExtBuf[0], ExtLen);
    // сбор строки расширения
    for i := 0 to ExtLen - 1 do
      Result := Result + Chr(ExtBuf[i]);
  finally
    CloseFile(F);
  end;
end;

// Показ статистики
procedure TForm1.ShowCompressStats(const Stats: TArchiverStats;
                                   const SrcFile: string);
var
  Msg: string;
begin
  Msg :=
    'Сжатие завершено успешно!' + #13#10 +
    'Исходный файл:     ' + ExtractFileName(SrcFile) + #13#10 +
    'Размер до сжатия:  ' + FormatBytes(Stats.SrcSize) + #13#10 +
    'Размер после:      ' + FormatBytes(Stats.DstSize) + #13#10 +
    'Степень сжатия:    ' + FormatFloat('0.00', Stats.Ratio) + '%' + #13#10 +
    'Затраченное время: ' + IntToStr(Stats.ElapsedMs) + ' мс';
  ShowMessage(Msg);
end;

// показ сообщения
procedure TForm1.ShowDecompressStats(const Stats: TArchiverStats;
                                     const SrcFile: string);
var
  Msg: string;
begin
  Msg :=
    'Распаковка завершена успешно!' + #13#10 +
    'Архив:               ' + ExtractFileName(SrcFile) + #13#10 +
    'Размер архива:       ' + FormatBytes(Stats.SrcSize) + #13#10 +
    'Восстановлено:       ' + FormatBytes(Stats.DstSize) + #13#10 +
    'Затраченное время:   ' + IntToStr(Stats.ElapsedMs) + ' мс';
  ShowMessage(Msg);
end;

// Создание экземпляра архиватора
procedure TForm1.FormCreate(Sender: TObject);
begin
  FArchiver := TArchiver.Create;
end;

//  Освобождение памяти при закрытии формы
procedure TForm1.FormDestroy(Sender: TObject);
begin
  FArchiver.Free;
end;

// открытие диалога
procedure TForm1.BtnBrowseClick(Sender: TObject);
begin
  if Browse.Execute then
    EditPath.Text := Browse.FileName;
end;

// хэндл кнопи сжатия
procedure TForm1.BtnCompressClick(Sender: TObject);
var
  Stats : TArchiverStats;
begin
  if EditPath.Text = '' then begin
    ShowMessage('Выберите файл для сжатия!');
    Exit;
  end;
  // Архив всегда сохраняется в формате .hcf
  SaveAfterCompress.Filter     := 'Архив Хаффмана (*.hcf)|*.hcf';
  SaveAfterCompress.DefaultExt := 'hcf';
  if SaveAfterCompress.Execute then begin
    Stats := FArchiver.CompressFile(EditPath.Text, SaveAfterCompress.FileName);
    // Показываем статистику только если файл не был пустым
    if Stats.SrcSize > 0 then
      ShowCompressStats(Stats, EditPath.Text);
  end;
end;

// хэндл кнопки декомпрессии
procedure TForm1.BtnDecompressClick(Sender: TObject);
var
  Stats    : TArchiverStats;
  Ext      : string;
  ExtUpper : string;
  Filter   : string;
  DefaultExt: string;
begin
  if EditPath.Text = '' then begin
    ShowMessage('Выберите .hcf файл для распаковки!');
    Exit;
  end;

  // выбранный файл действительно является архивом
  if LowerCase(ExtractFileExt(EditPath.Text)) <> '.hcf' then begin
    ShowMessage('Ошибка: выбранный файл не является архивом .hcf!' + #13#10 +
                'Пожалуйста, выберите файл с расширением .hcf');
    Exit;
  end;

  // чтение оригинальное расширение из заголовка архива
  Ext := ReadExtFromArchive(EditPath.Text);

  // настройка филтра диалога под тип восстанавливаемого файла
  if Ext <> '' then begin
    ExtUpper   := UpperCase(Copy(Ext, 2, 255));
    DefaultExt := Copy(Ext, 2, 255);
    Filter     := ExtUpper + '-файл (*' + Ext + ')|*' + Ext +
                  '|Все файлы (*.*)|*.*';
  end
  else
  begin
    // Если расширение не сохранено то любой тип
    DefaultExt := '';
    Filter     := 'Все файлы (*.*)|*.*';
  end;

  SaveAfterDecompress.Filter     := Filter;
  SaveAfterDecompress.DefaultExt := DefaultExt;
  SaveAfterDecompress.FileName   := '';

  if SaveAfterDecompress.Execute then begin
    try
      Stats := FArchiver.DecompressFile(EditPath.Text, SaveAfterDecompress.FileName);
      ShowDecompressStats(Stats, EditPath.Text);
    except
      // Исключение на счет повреждения архива в случае возникновения ошибки при вызове других функций
      ShowMessage('Ошибка распаковки: файл повреждён');
    end;
  end;
end;

end.
