// Sorted by the primary key, with OnFindRecord and OnNextRecord.
page 50110 "LT R6 Q3E P"
{
    PageType = ListPart;
    SourceTable = "LT R6 Line";
    SourceTableView = sorting(Doc, "Line No.") where(Kind = const('S'));
    Editable = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartSel)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('sel');
                    Log.Add('=' + Selection());
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('F' + Which + ':' + Format(Found, 0, 2) + Format(Rec."Line No."));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N' + Format(Steps) + '=' + Format(Moved) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;

    procedure Selection(): Text
    var
        Sel: Record "LT R6 Line";
    begin
        CurrPage.SetSelectionFilter(Sel);
        exit(Format(Sel.Count()) + '~' + Sel.GetFilters());
    end;

    var
        Log: Codeunit "LT R6 Log";
}

page 50111 "LT R6 Q3E H"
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
            }
            part(Lines; "LT R6 Q3E P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    var
        Log: Codeunit "LT R6 Log";
}

codeunit 50112 "LT R6 Q3E Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R6 Q3E H")
    var
        Step: Text;
        Res: Text;
        i: Integer;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do begin
            Res := '';
            case Step of
                'FE':
                    Host.Lines.Filter.SetFilter("Line No.", '>50');
                'SLNK':
                    Host.LinkFld.SetValue(2);
                'NX19':
                    for i := 1 to 19 do
                        Res := '=' + Format(Host.Lines.Next(), 0, 2);
                'CA':
                    Host.Cancel().Invoke();
                'OK':
                    Host.OK().Invoke();
            end;
            Obs += Step + Res + '[' + Log.Take() + '] ';
        end;
    end;

    local procedure Run(Rows: Integer; Old: Integer; Script: Text)
    var
        Data: Codeunit "LT R6 Data";
        Row: Record "LT R6 Head";
        Host: Page "LT R6 Q3E H";
        Result: Action;
        Step: Text;
    begin
        Data.Fill(Rows, Old);
        Log.Take();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        Row.Get(1);
        Host.SetRecord(Row);
        Host.LookupMode(true);
        Result := Host.RunModal();
        Obs += 'result=' + Format(Result, 0, 9) + ' after[' + Log.Take() + '] ';
        Obs += 'sel{' + Host.SelText() + '} sellog[' + Log.Take() + ']';
        Error('O: %1', Obs);
    end;

    // A filter leaves the editable part without a row, then a new linked value (linked_part_lands_at_start).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure O3_FE_SLNK_OK_1()
    begin
        Run(1, 3, 'FE,SLNK,OK');
    end;

    // Next() to the last rows of a full load (next_reaches_load_end).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure NX19_CA_20()
    begin
        Run(20, -1, 'NX19,CA');
    end;
}
