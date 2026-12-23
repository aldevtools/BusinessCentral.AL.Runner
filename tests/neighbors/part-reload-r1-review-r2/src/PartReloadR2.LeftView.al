// A standing row that the write moves out of the part's view while it stays stored (not measured: main's path). The link
// field is outside the primary key, so a ModifyAll may write it.
table 94963 "RL Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Cmd; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "RL Line";
            begin
                Line.SetRange("Head No.", "No.");
                case Cmd of
                    'OUT':
                        Line.SetRange(Entry, 1);
                    'OUTOTHER':
                        Line.SetRange(Entry, 3);
                end;
                Line.ModifyAll("Head No.", 'H9');
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 94964 "RL Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Entry; Integer) { }
        field(2; "Head No."; Code[20]) { }
    }
    keys { key(PK; Entry) { Clustered = true; } }
}

page 94975 "RL Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RL Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Entry; Rec.Entry) { }
                field("Head No."; Rec."Head No.") { }
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r ' + Format(Rec.Entry));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c ' + Format(Rec.Entry));
    end;
}

page 94976 "RL Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "RL Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Cmd; Rec.Cmd) { }
            }
            part(Lines; "RL Lines")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

codeunit 94977 "RL Left View Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Cell(Cmd: Code[20])
    var
        Head: Record "RL Head";
        Line: Record "RL Line";
        Host: TestPage "RL Card";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H2';
        Head.Insert();
        for I := 1 to 3 do begin
            Line.Entry := I;
            Line."Head No." := 'H2';
            Line.Insert();
        end;
        Commit();
        Host.OpenEdit();
        Log.Reset();
        Host.Cmd.SetValue(Cmd);
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('part', Host.Lines.Entry.Value() + '/' + Host.Lines."Head No.".Value());
        Observer.Observe('read log', Log.Take());
        Host.Close();
        Observer.Verify();
    end;

    [Test]
    procedure H3_Out_Other()
    begin
        Cell('OUTOTHER');
    end;

    [Test]
    procedure H3_Out_Current()
    begin
        Cell('OUT');
    end;

    [Test]
    procedure H3_Out_All()
    begin
        Cell('OUTALL');
    end;
}
