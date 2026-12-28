// Review round 7: a part that is not editable and holds more than its first load, then an action or an Update of the host.
page 50150 "LT R8 Ro P"
{
    PageType = ListPart;
    SourceTable = "LT R6 Line";
    SourceTableView = where(Kind = const('S'));
    Editable = false;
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

    trigger OnOpenPage()
    begin
        case Log.SortKey() of
            'K':
                Rec.SetCurrentKey(Cust);
            'KD':
                begin
                    Rec.SetCurrentKey(Cust);
                    Rec.Ascending(false);
                end;
            'U':
                Rec.SetCurrentKey(Note);
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Line No."));
    end;

    procedure Upd()
    begin
        CurrPage.Update(false);
    end;

    var
        Log: Codeunit "LT R6 Log";
}

page 50151 "LT R8 Ro H"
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
                        if Menu = 3 then
                            CurrPage.Lines.Page.Upd();
                    end;
                }
                field(FldCtl; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('hVal');
                        CurrPage.Lines.Page.Upd();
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

    var
        Log: Codeunit "LT R6 Log";
        Menu: Integer;
}

codeunit 50152 "LT R8 Ro Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "LT R6 Log";
        Steps: List of [Text];
        Obs: Text;

    [ModalPageHandler]
    procedure ModalHandler(var Host: TestPage "LT R8 Ro H")
    var
        Step: Text;
        Res: Text;
        i: Integer;
    begin
        Obs += 'open[' + Log.Take() + '] ';
        foreach Step in Steps do begin
            Res := '';
            case Step of
                'M2':
                    Host.MenuCtl.SetValue(2);
                'M3':
                    Host.MenuCtl.SetValue(3);
                'F3':
                    Host.FldCtl.SetValue(3);
                'HACT':
                    Host.HostAct.Invoke();
                'LAST':
                    Res := '=' + Format(Host.Lines.Last(), 0, 2);
                'PREV':
                    Res := '=' + Format(Host.Lines.Previous(), 0, 2);
                'NX19':
                    for i := 1 to 19 do
                        Res := '=' + Format(Host.Lines.Next(), 0, 2);
                'OK':
                    Host.OK().Invoke();
            end;
            Obs += Step + Res + '[' + Log.Take() + '] ';
        end;
    end;

    local procedure Run(SortKey: Text; Rows: Integer; Script: Text)
    var
        Data: Codeunit "LT R6 Data";
        Row: Record "LT R6 Head";
        Host: Page "LT R8 Ro H";
        Result: Action;
        Step: Text;
    begin
        Data.Fill(Rows, -1);
        Log.Take();
        Log.SetSortKey(SortKey);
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

    // A host action reads the first load alone (HOQAP1R/LAST_HACT_SEL_OK_21).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Q_LAST_HACT_OK_21()
    begin
        Run('Q', 21, 'LAST,HACT,OK');
    end;

    // The link field, both orders, on the last row (HOKAP1R and HOKDP1R/LAST_M2_SEL_OK_21).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_M2_OK_21()
    begin
        Run('K', 21, 'LAST,M2,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure KD_LAST_M2_OK_21()
    begin
        Run('KD', 21, 'LAST,M2,OK');
    end;

    // Descending, a load of 20 rows that ends the view (SOKDP1R/NX19_M2_SEL_OK_20).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure KD_NX19_M2_OK_20()
    begin
        Run('KD', 20, 'NX19,M2,OK');
    end;

    // Without a cell: another row than the last one, 20 rows ascending, a key the link does not bind. The Update ends the rule.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_PREV_M2_OK_21()
    begin
        Run('K', 21, 'LAST,PREV,M2,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_NX19_M2_OK_20()
    begin
        Run('K', 20, 'NX19,M2,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure U_LAST_M2_OK_21()
    begin
        Run('U', 21, 'LAST,M2,OK');
    end;

    // Less than a load, on the last row (HOKAP1R/LAST_M2_SEL_OK_2): the row stays pending.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_M2_OK_2()
    begin
        Run('K', 2, 'LAST,M2,OK');
    end;

    // Less than a load, without a cell: another row than the last one, a key the link does not bind. The Update ends the rule.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_PREV_M2_OK_3()
    begin
        Run('K', 3, 'LAST,PREV,M2,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure U_LAST_M2_OK_2()
    begin
        Run('U', 2, 'LAST,M2,OK');
    end;

    // Review round 8: the row counts between 2 and a load (HOKAP1R and HOKDP1R/LAST_M2_SEL_OK_3, _10 and _19).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure KD_LAST_M2_OK_3()
    begin
        Run('KD', 3, 'LAST,M2,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_M2_OK_19()
    begin
        Run('K', 19, 'LAST,M2,OK');
    end;

    // The part's own Update. BC reads what it reads after the host's (HOKAP1R and HOKDP1R/LAST_M3_SEL_OK_3 and _21); served with
    // more rows than a load only, the 3 row ones answer as main (differences.tsv).
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_M3_OK_3()
    begin
        Run('K', 3, 'LAST,M3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure KD_LAST_M3_OK_3()
    begin
        Run('KD', 3, 'LAST,M3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_M3_OK_21()
    begin
        Run('K', 21, 'LAST,M3,OK');
    end;

    // Without a cell: the part's own Update on another row, or sorted by a key the link does not bind. The Update ends the rule.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_PREV_M3_OK_3()
    begin
        Run('K', 3, 'LAST,PREV,M3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure U_LAST_M3_OK_3()
    begin
        Run('U', 3, 'LAST,M3,OK');
    end;

    // Review round 10: the part's own Update asked for by a control bound to a table field (F3). Served on the first row,
    // as for a page variable; on another row the Update ends the rule, so the head answers as main.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure PK_F3_OK_2()
    begin
        Run('', 2, 'F3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure PK_LAST_F3_OK_2()
    begin
        Run('', 2, 'LAST,F3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_F3_OK_2()
    begin
        Run('K', 2, 'F3,OK');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure K_LAST_F3_OK_21()
    begin
        Run('K', 21, 'LAST,F3,OK');
    end;
}
