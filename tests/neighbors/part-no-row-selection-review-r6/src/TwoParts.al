// Review round 7: the rule ends at a call on the first part while the second one was filtered and still owes the read of its
// row. No cell of Business Central holds this shape, so the read main makes has to stay.
page 50140 "LT R8 First P"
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
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PartAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('pAct');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Reload()
    begin
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT R6 Log";
}

page 50141 "LT R8 Second P"
{
    PageType = ListPart;
    SourceTable = "LT R6 Line";
    SourceTableView = where(Kind = const('T'));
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
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('2R' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "LT R6 Log";
}

page 50142 "LT R8 Two H"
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
                        case Menu of
                            2:
                                CurrPage.Update(false);
                            3:
                                CurrPage.Lines.Page.Reload();
                        end;
                    end;
                }
            }
            part(Lines; "LT R8 First P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
            part(Lines2; "LT R8 Second P")
            {
                ApplicationArea = All;
                SubPageLink = Cust = field("Link No.");
            }
        }
    }

    var
        Log: Codeunit "LT R6 Log";
        Menu: Integer;
}

codeunit 50143 "LT R8 Two Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R8 Two H")
    var
        Step: Text;
        Res: Text;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do begin
            Res := '';
            case Step of
                'F1':
                    Host.Lines.Filter.SetFilter("Line No.", '>0');
                'F2':
                    Host.Lines2.Filter.SetFilter("Line No.", '>202');
                'M2':
                    Host.MenuCtl.SetValue(2);
                'M3':
                    Host.MenuCtl.SetValue(3);
                'NEXT':
                    Res := '=' + Format(Host.Lines.Next(), 0, 2);
                'LAST':
                    Res := '=' + Format(Host.Lines.Last(), 0, 2);
                'PACT':
                    Host.Lines.PartAct.Invoke();
                'OK':
                    Host.OK().Invoke();
            end;
            Obs += Step + Res + '[' + Log.Take() + '] ';
        end;
    end;

    local procedure Run(Rows: Integer; Script: Text)
    var
        Data: Codeunit "LT R6 Data";
        Row: Record "LT R6 Head";
        Line: Record "LT R6 Line";
        Host: Page "LT R8 Two H";
        Result: Action;
        Step: Text;
        i: Integer;
    begin
        Data.Fill(Rows, -1);
        for i := 201 to 205 do begin
            Line.Init();
            Line.Doc := 'T1';
            Line."Line No." := i;
            Line.Cust := 1;
            Line.Kind := 'T';
            Line.Insert();
        end;
        Log.Take();
        Clear(Obs);
        Clear(Steps);
        foreach Step in Script.Split(',') do
            Steps.Add(Step);
        Row.Get(1);
        Host.SetRecord(Row);
        Host.LookupMode(true);
        Result := Host.RunModal();
        Obs += 'result=' + Format(Result, 0, 9) + ' after[' + Log.Take() + ']';
        Error('O: %1', Obs);
    end;

    // The Update of the first part, which holds more loads, ends the rule: the second part reads its row first.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure F2_LAST_M3_OK_21()
    begin
        Run(21, 'F2,LAST,M3,OK');
    end;

    // The same with an Update of the host, which reaches both parts.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure F2_LAST_M2_OK_21()
    begin
        Run(21, 'F2,LAST,M2,OK');
    end;

    // The first part itself was filtered and moved before its Update ends the rule.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure F1_NEXT_M3_OK_3()
    begin
        Run(3, 'F1,NEXT,M3,OK');
    end;

    // The first part's own action on its new line ends the rule (landed_part_after_own_action).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure F2_NEXT_PACT_OK_1()
    begin
        Run(1, 'F2,NEXT,PACT,OK');
    end;
}
