// Sorted by another key than the primary one: without and with OnFindRecord.
page 50120 "LT R6 K1E P"
{
    PageType = ListPart;
    SourceTable = "LT R6 Line";
    SourceTableView = sorting(Cust) where(Kind = const('S'));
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

page 50121 "LT R6 K1E H"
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
            part(Lines; "LT R6 K1E P")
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
        Menu: Integer;
}

codeunit 50122 "LT R6 K1E Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R6 K1E H")
    var
        Step: Text;
        Res: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do begin
            Res := '';
            case Step of
                'SLNK':
                    Host.LinkFld.SetValue(2);
                'M2':
                    Host.MenuCtl.SetValue(2);
                'NEXT':
                    Res := '=' + Format(Host.Lines.Next(), 0, 2);
                'LAST':
                    Res := '=' + Format(Host.Lines.Last(), 0, 2);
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
        Host: Page "LT R6 K1E H";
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

    // An own action on the new line with no other landed part (landed_parts_before_call).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure NEXT_SEL_OK_1()
    begin
        Run(1, -1, 'NEXT,SEL,OK');
    end;

    // One load, first row: Update reads again (landed_part_after_update).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure O3_SLNK_M2_SEL_OK_2()
    begin
        Run(2, 3, 'SLNK,M2,SEL,OK');
    end;

    // One row of an editable part: Update ends the rule, as main (on HOKAP1E/LAST_M2_SEL_OK_1 BC reads something else).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure LAST_M2_SEL_OK_1()
    begin
        Run(1, -1, 'LAST,M2,SEL,OK');
    end;

    // Editable and more than one load: Update ends the rule (landed_part_after_update).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure O3_SLNK_M2_SEL_OK_21()
    begin
        Run(21, 3, 'SLNK,M2,SEL,OK');
    end;
}
