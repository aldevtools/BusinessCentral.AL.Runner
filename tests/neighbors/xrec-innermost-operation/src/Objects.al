// The shapes next to assumption xrec-innermost-operation: which operation runs on the variable, nested in which code, and
// which code calls the table procedure. The mode in "XN Log" says what the codeunit does that every trigger calls.
table 50100 "XN Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { trigger OnValidate() var S: Codeunit "XN Step"; begin S.OnName(Rec); end; }
        field(3; Qty; Integer) { trigger OnValidate() var S: Codeunit "XN Step"; begin S.OnQty(Rec); end; }
        field(4; Note; Text[30]) { trigger OnValidate() var S: Codeunit "XN Step"; begin S.OnNote(Rec); end; }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnInsert() var S: Codeunit "XN Step"; begin S.OnWrite(Rec, 'I'); end;
    trigger OnModify() var S: Codeunit "XN Step"; begin S.OnWrite(Rec, 'M'); end;
    trigger OnDelete() var S: Codeunit "XN Step"; begin S.OnWrite(Rec, 'D'); end;
    trigger OnRename() var S: Codeunit "XN Step"; begin S.OnWrite(Rec, 'R'); end;

    procedure Read(Tag: Text)
    var
        Log: Codeunit "XN Log";
    begin
        Log.Add(Tag + '=' + xRec.Name + '/' + Format(xRec.Qty));
    end;

    procedure ValidateQtyOn(var Target: Record "XN Row")
    begin
        Target.Validate(Qty, 2);
    end;

    procedure Assign()
    begin
        xRec.Name := 'w';
    end;
}

tableextension 50101 "XN Row Ext" extends "XN Row"
{
    fields
    {
        field(50101; "Ext Qty"; Integer)
        {
            trigger OnValidate()
            begin
                Rec.Name := 'm';
                Rec.Validate(Qty, 5);
            end;
        }
    }
}

interface "XN IReader"
{
    procedure Read(var Row: Record "XN Row"; Tag: Text);
}

codeunit 50102 "XN Reader" implements "XN IReader"
{
    procedure Read(var Row: Record "XN Row"; Tag: Text) begin Row.Read(Tag); end;
    procedure ReadCopy(Row: Record "XN Row"; Tag: Text) begin Row.Read(Tag); end;
}

codeunit 50103 "XN Single Reader"
{
    SingleInstance = true;

    procedure Read(var Row: Record "XN Row"; Tag: Text) begin Row.Read(Tag); end;
}

codeunit 50104 "XN Runner"
{
    TableNo = "XN Row";

    trigger OnRun() begin Rec.Read('run'); end;
}

codeunit 50105 "XN Log"
{
    SingleInstance = true;

    var
        Mode, Lines : Text;

    procedure Start(NewMode: Text) begin Mode := NewMode; Lines := ''; end;
    procedure Is(Asked: Text): Boolean begin exit(Mode = Asked); end;
    procedure GetMode(): Text begin exit(Mode); end;
    procedure Add(Line: Text) begin Lines += Line + ';'; end;
    procedure Get(): Text begin exit(Lines); end;
}

codeunit 50106 "XN Step"
{
    procedure OnName(var Row: Record "XN Row")
    var
        Other: Record "XN Row";
        Log: Codeunit "XN Log";
        Reader: Codeunit "XN Reader";
        Single: Codeunit "XN Single Reader";
        Tests: Codeunit "XN Tests";
        IReader: Interface "XN IReader";
    begin
        case Log.GetMode() of
            'single': Single.Read(Row, 'N');
            'test codeunit': Tests.ReadRow(Row, 'N');
            'interface': begin IReader := Reader; IReader.Read(Row, 'N'); end;
            'run': Codeunit.Run(Codeunit::"XN Runner", Row);
            'copy': Reader.ReadCopy(Row, 'N');
            'assign': begin Row.Assign(); Row.Read('N'); end;
            'insert': Row.Insert(true);
            'modify': begin Row.Modify(true); Row.Read('N'); end;
            'delete': Row.Delete(true);
            'rename': Row.Rename('R');
            'qty', 'three': begin Row.Validate(Qty, 7); Row.Read('N'); end;
            'other variable': begin Other.ValidateQtyOn(Row); Row.Read('N'); end;
            'other': begin Other."No." := 'O'; Other.Name := 'o'; Other.Insert(true); Row.Read('N'); end;
        end;
    end;

    procedure OnQty(var Row: Record "XN Row")
    var
        Log: Codeunit "XN Log";
    begin
        case Log.GetMode() of
            'qty', 'other variable', 'extension field': Row.Read('Q');
            'three': Row.Validate(Note, 'n');
        end;
    end;

    procedure OnNote(var Row: Record "XN Row")
    var
        Log: Codeunit "XN Log";
    begin
        if Log.Is('three') then
            Row.Read('T');
    end;

    procedure OnWrite(var Row: Record "XN Row"; Tag: Text)
    var
        Log: Codeunit "XN Log";
        Reader: Codeunit "XN Reader";
        Single: Codeunit "XN Single Reader";
        Tests: Codeunit "XN Tests";
        IReader: Interface "XN IReader";
    begin
        case Log.GetMode() of
            'insert', 'modify', 'delete', 'rename', 'other', 'write': Row.Read(Tag);
            'write single': Single.Read(Row, Tag);
            'write test codeunit': Tests.ReadRow(Row, Tag);
            'write interface': begin IReader := Reader; IReader.Read(Row, Tag); end;
            'write run': Codeunit.Run(Codeunit::"XN Runner", Row);
            'write copy': Reader.ReadCopy(Row, Tag);
        end;
    end;
}

page 50107 "XN Card"
{
    PageType = Card;
    SourceTable = "XN Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}
