program HuffmanArchiver;

uses
  Vcl.Forms,
  MainForm in 'MainForm.pas' {Form2},
  Archiver in 'Archiver.pas',
  MinHeap in 'MinHeap.pas',
  LinkedList in 'LinkedList.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
