// Review round 12: a control of the host bound to a table field asks for an Update, of the host or of the part. The rule ends
// there, so from that step on main and head answer the same.
page 50160 "LT R12 Ed P"
{
    PageType = ListPart;
    SourceTable = "LT R6 Line";
    SourceTableView = where(Kind = const('S'));
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Log.Add('N' + Format(Steps));
        exit(Rec.Next(Steps));
    end;

    procedure Upd()
    begin
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT R6 Log";
}

page 50161 "LT R12 Ro H"
{
    PageType = ListPlus;
    SourceTable = "LT R6 Head";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(HostUpd; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                        Log.Add('hVal');
                    end;
                }
            }
            part(Lines; "LT R8 Ro P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
        }
    }

    var
        Log: Codeunit "LT R6 Log";
}

page 50162 "LT R12 Ed H"
{
    PageType = ListPlus;
    SourceTable = "LT R6 Head";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(LinkFld; Rec."Link No.") { ApplicationArea = All; }
                field(HostUpd; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                        Log.Add('hVal');
                    end;
                }
                field(PartUpd; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Upd();
                        Log.Add('hVal');
                    end;
                }
            }
            part(Lines; "LT R12 Ed P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
        }
    }

    var
        Log: Codeunit "LT R6 Log";
}

codeunit 50163 "LT R12 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ReadOnlyHandler(var Host: TestPage "LT R12 Ro H")
    var
        Step: Text;
    begin
        Log.Take();
        foreach Step in Steps do begin
            case Step of
                'G':
                    Host.Lines.Filter.SetFilter("Line No.", '>0');
                'NEXT':
                    Host.Lines.Next();
                'HUPD':
                    Host.HostUpd.SetValue(3);
                'OK':
                    Host.OK().Invoke();
            end;
            Note(Step);
        end;
    end;

    [ModalPageHandler]
    procedure EditableHandler(var Host: TestPage "LT R12 Ed H")
    var
        Step: Text;
    begin
        Log.Take();
        foreach Step in Steps do begin
            case Step of
                'G':
                    Host.Lines.Filter.SetFilter("Line No.", '>0');
                'NEXT':
                    Host.Lines.Next();
                'HUPD':
                    Host.HostUpd.SetValue(3);
                'PUPD':
                    Host.PartUpd.SetValue(3);
                'SLNK':
                    Host.LinkFld.SetValue(2);
                'OK':
                    Host.OK().Invoke();
            end;
            Note(Step);
        end;
    end;

    // Main reads the row a filter lands on once more at the filter, the head does not: only the steps from the Update on are compared.
    local procedure Note(Step: Text)
    var
        Read: Text;
    begin
        Read := Log.Take();
        if (Obs = '') and (Step in ['G', 'NEXT']) then
            exit;
        Obs += Step + '[' + Read + '] ';
    end;

    local procedure Prepare(Rows: Integer; Old: Integer; Script: Text; var Row: Record "LT R6 Head")
    var
        Data: Codeunit "LT R6 Data";
        Step: Text;
    begin
        Data.Fill(Rows, Old);
        Log.SetSortKey('');
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        Row.Get(1);
    end;

    local procedure ReadOnlyPart(Rows: Integer; Script: Text)
    var
        Row: Record "LT R6 Head";
        Host: Page "LT R12 Ro H";
    begin
        Prepare(Rows, -1, Script, Row);
        Host.SetRecord(Row);
        Host.LookupMode(true);
        Host.RunModal();
        Error('O: %1 after[%2]', Obs, Log.Take());
    end;

    local procedure EditablePart(Rows: Integer; Old: Integer; Script: Text)
    var
        Row: Record "LT R6 Head";
        Host: Page "LT R12 Ed H";
    begin
        Prepare(Rows, Old, Script, Row);
        Host.SetRecord(Row);
        Host.LookupMode(true);
        Host.RunModal();
        Error('O: %1 after[%2]', Obs, Log.Take());
    end;

    // The part stands on a later row: the host's Update reads the rows around it (host_update_keeps_part_row).
    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure G_NEXT_HUPD_OK_2()
    begin
        ReadOnlyPart(2, 'G,NEXT,HUPD,OK');
    end;

    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure G_NEXT_HUPD_OK_3()
    begin
        ReadOnlyPart(3, 'G,NEXT,HUPD,OK');
    end;

    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure G_NEXT_HUPD_OK_20()
    begin
        ReadOnlyPart(20, 'G,NEXT,HUPD,OK');
    end;

    // The filter's read is still pending at the Update.
    [Test]
    [HandlerFunctions('ReadOnlyHandler')]
    procedure G_HUPD_OK_3()
    begin
        ReadOnlyPart(3, 'G,HUPD,OK');
    end;

    [Test]
    [HandlerFunctions('EditableHandler')]
    procedure G_PUPD_OK_3()
    begin
        EditablePart(3, -1, 'G,PUPD,OK');
    end;

    // The part shows no row at the Update, then a new linked value gives it rows.
    [Test]
    [HandlerFunctions('EditableHandler')]
    procedure HUPD_SLNK_OK_3()
    begin
        EditablePart(3, 0, 'HUPD,SLNK,OK');
    end;

    [Test]
    [HandlerFunctions('EditableHandler')]
    procedure PUPD_SLNK_OK_3()
    begin
        EditablePart(3, 0, 'PUPD,SLNK,OK');
    end;

    // Each with a filter and a move before the OK.
    [Test]
    [HandlerFunctions('EditableHandler')]
    procedure HUPD_SLNK_G_NEXT_OK_3()
    begin
        EditablePart(3, 0, 'HUPD,SLNK,G,NEXT,OK');
    end;

    [Test]
    [HandlerFunctions('EditableHandler')]
    procedure PUPD_SLNK_G_NEXT_OK_3()
    begin
        EditablePart(3, 0, 'PUPD,SLNK,G,NEXT,OK');
    end;
}
