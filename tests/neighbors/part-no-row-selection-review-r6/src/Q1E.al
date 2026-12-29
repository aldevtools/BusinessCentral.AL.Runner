// Sorted by the primary key, no OnFindRecord.
page 50100 "LT R6 Q1E P"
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

page 50101 "LT R6 Q1E H"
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
                field(MenuCtl; Menu)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('hVal');
                        if Menu = 2 then
                            CurrPage.Update(false);
                    end;
                }
                field(LinkFld; Rec."Link No.") { ApplicationArea = All; }
            }
            part(Lines; "LT R6 Q1E P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('hAct');
                end;
            }
        }
    }

    procedure SelText(): Text
    begin
        exit(CurrPage.Lines.Page.Selection());
    end;

    var
        Log: Codeunit "LT R6 Log";
        Menu: Integer;
}

codeunit 50102 "LT R6 Q1E Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R6 Q1E H")
    var
        Step: Text;
        Res: Text;
        i: Integer;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do begin
            Res := '';
            case Step of
                'SLNK':
                    Host.LinkFld.SetValue(2);
                'HACT':
                    Host.HostAct.Invoke();
                'M2':
                    Host.MenuCtl.SetValue(2);
                'NX19':
                    for i := 1 to 19 do
                        Res := '=' + Format(Host.Lines.Next(), 0, 2);
                'SEL':
                    Host.Lines.PartSel.Invoke();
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
        Host: Page "LT R6 Q1E H";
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

    // Held loads are read again after a host action (landed_part_reads_again).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure O3_SLNK_HACT_SEL_OK_21()
    begin
        Run(21, 3, 'SLNK,HACT,SEL,OK');
    end;

    // Update on a part sorted by its primary key reads again (landed_part_after_update).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure O3_SLNK_M2_SEL_OK_21()
    begin
        Run(21, 3, 'SLNK,M2,SEL,OK');
    end;

    // Next() that reaches the end of a full load ends the rule (next_reaches_load_end).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure NX19_OK_45()
    begin
        Run(45, -1, 'NX19,OK');
    end;
}
