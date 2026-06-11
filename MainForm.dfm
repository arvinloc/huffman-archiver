object Form1: TForm1
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu, biMinimize]
  BorderStyle = bsSingle
  Caption = 'Huffman Archiver'
  ClientHeight = 381
  ClientWidth = 711
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  TextHeight = 13
  object EditPath: TEdit
    Left = 0
    Top = 2
    Width = 617
    Height = 21
    ReadOnly = True
    TabOrder = 0
  end
  object BtnBrowse: TButton
    Left = 623
    Top = 0
    Width = 75
    Height = 25
    Caption = #1054#1073#1079#1086#1088'...'
    TabOrder = 1
    OnClick = BtnBrowseClick
  end
  object BtnCompress: TButton
    Left = 0
    Top = 254
    Width = 120
    Height = 40
    Caption = #1057#1078#1072#1090#1100
    TabOrder = 2
    OnClick = BtnCompressClick
  end
  object BtnDecompress: TButton
    Left = 572
    Top = 254
    Width = 120
    Height = 40
    Caption = #1056#1072#1089#1087#1072#1082#1086#1074#1072#1090#1100
    TabOrder = 3
    OnClick = BtnDecompressClick
  end
  object Browse: TOpenDialog
    Filter = 
      #1058#1077#1082#1089#1090#1086#1074#1099#1077' '#1092#1072#1081#1083#1099'|*.txt*|'#1044#1086#1082#1091#1084#1077#1085#1090#1099'|*.doc*; *.docx*; *.pdf*;|'#1046#1091#1088#1085#1072#1083 +
      #1100#1085#1099#1077' '#1092#1072#1081#1083#1099'|*.log*|'#1058#1072#1073#1083#1080#1095#1085#1099#1077' '#1090#1077#1082#1089#1090#1086#1074#1099#1077' '#1092#1072#1081#1083#1099'|*.csv*|'#1040#1088#1093#1080#1074' '#1061#1072#1092#1092#1084#1072#1085 +
      #1072'|*.hcf*'
    Left = 192
    Top = 200
  end
  object SaveAfterCompress: TSaveDialog
    Filter = #1040#1088#1093#1080#1074' '#1061#1072#1092#1092#1084#1072#1085#1072'|*.hcf*'
    Left = 320
    Top = 200
  end
  object SaveAfterDecompress: TSaveDialog
    Filter = '|*.txt*||*.docx*;*.pdf*;*.doc*;'
    Left = 456
    Top = 255
  end
end
