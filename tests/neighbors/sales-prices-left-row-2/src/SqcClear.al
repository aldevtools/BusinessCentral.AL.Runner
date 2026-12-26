// Probe: a source filter of OnInit taken away at a chosen moment, then a header OnValidate that filters out the current row
// (al-runner issue 6924). Object ids 50977 to 50981.

// local object: probe shape of its own (the moment the filter is taken away varies per cell)
table 50977 "NB SQC Cfg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Moment; Integer) { }
        field(3; FGroup; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// Moment: 1 = OnInit, 2 = OnOpenPage, 3 = first OnAfterGetRecord, 4 = first OnAfterGetCurrRecord, 0 = a header control or an action.
// local object: probe shape of its own (one per page instance, so that a row trigger takes the filter away once)
codeunit 50977 "NB SQC Clearer"
{
    var
        Done: Boolean;

    procedure SetMoment(Moment: Integer; FGroup: Integer)
    var
        Cfg: Record "NB SQC Cfg";
    begin
        Cfg.DeleteAll();
        Cfg.PK := '';
        Cfg.Moment := Moment;
        Cfg.FGroup := FGroup;
        Cfg.Insert();
    end;

    procedure At(var Row: Record "NB SQO Row"; Moment: Integer)
    var
        Cfg: Record "NB SQC Cfg";
    begin
        if Done or not Cfg.Get('') then
            exit;
        if Cfg.Moment = Moment then begin
            Done := true;
            Take(Row);
        end;
    end;

    procedure Take(var Row: Record "NB SQO Row")
    var
        Cfg: Record "NB SQC Cfg";
    begin
        if not Cfg.Get('') then
            exit;
        Row.FilterGroup(Cfg.FGroup);
        Row.SetRange(Grp);
        Row.FilterGroup(0);
    end;
}

// local object: probe shape of its own (a source filter taken away at a chosen moment)
page 50977 "NB SQC List"
{
    PageType = List;
    SourceTable = "NB SQO Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(KClear; KClear)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Clearer.Take(Rec);
                    end;
                }
                field(Measured; Measured)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('M:start ' + Rec.Tag);
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                        Log.Add('M:done ' + Rec.Tag);
                    end;
                }
            }
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Clearer.Take(Rec);
                end;
            }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 2);
        Clearer.At(Rec, 1);
    end;

    trigger OnOpenPage()
    begin
        Clearer.At(Rec, 2);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Clearer.At(Rec, 4);
        Log.Add('C:' + Rec.Tag);
    end;

    var
        Clearer: Codeunit "NB SQC Clearer";
        KClear: Code[50];
        Measured: Code[50];
}

// local object: probe shape of its own (a source filter taken away at a chosen moment)
page 50978 "NB SQC Rec List"
{
    PageType = List;
    SourceTable = "NB SQO Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(KClear; KClear)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Clearer.Take(Rec);
                    end;
                }
                field(Measured; Measured)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB SQO Log Mgt";
                    begin
                        Log.Add('M:start ' + Rec.Tag);
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                        Log.Add('M:done ' + Rec.Tag);
                    end;
                }
            }
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Clearer.Take(Rec);
                end;
            }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Log.SourceFilter(Rec, 2);
        Clearer.At(Rec, 1);
    end;

    trigger OnOpenPage()
    begin
        Clearer.At(Rec, 2);
    end;

    trigger OnAfterGetRecord()
    begin
        Clearer.At(Rec, 3);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB SQO Log Mgt";
    begin
        Clearer.At(Rec, 4);
        Log.Add('C:' + Rec.Tag);
    end;

    var
        Clearer: Codeunit "NB SQC Clearer";
        KClear: Code[50];
        Measured: Code[50];
}

codeunit 50979 "NB SQC Clear Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQO Log Mgt";

    [Test]
    procedure SQ_C_OnInit0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnInit0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnOpen0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnOpen0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetCurr0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 4, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetCurr0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 4, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Ctl0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 0, true, false, 'KClear', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Ctl0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 0, true, false, 'KClear', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_CtlRead0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 0, true, false, 'R,KClear', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_CtlRead0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 0, true, false, 'R,KClear', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Act0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 0, true, false, 'A', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Act0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 0, true, false, 'A', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_ActRead0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 0, true, false, 'R,A', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_ActRead0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 0, true, false, 'R,A', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnInit2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 1, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnInit2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 1, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnOpen2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 2, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_OnOpen2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 2, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetCurr2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 4, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetCurr2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 4, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Ctl2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 2, true, false, 'KClear', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Ctl2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 2, true, false, 'KClear', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_CtlRead2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 2, true, false, 'R,KClear', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_CtlRead2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 2, true, false, 'R,KClear', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Act2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 2, true, false, 'A', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_Act2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 2, true, false, 'A', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_ActRead2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 0, 2, 2, true, false, 'R,A', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_ActRead2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 0, 2, 2, true, false, 'R,A', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    local procedure Steps(var P: TestPage "NB SQC List"; Ops: Text)
    var
        Op: Text;
        Dummy: Text;
    begin
        foreach Op in Ops.Split(',') do
            case Op of
                '':
                    ;
                'L':
                    P.Last();
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
                'G':
                    P.GoToKey(3);
                'R':
                    Dummy := P.Tag.Value();
                'X':
                    Log.Clear();
                    'KClear':
                    P.KClear.SetValue('V');
                'A':
                    P.ClearAct.Invoke();
            else
                    Error('APP unknown op %1', Op);
            end;
    end;

    local procedure MeasuredText(Outcome: Text; Current: Text): Text
    var
        Pos: Integer;
    begin
        if Current = '' then
            Current := 'A';
        case Outcome of
            'first':
                exit(Current + '..');
            'later':
                begin
                    Pos := StrPos('ABCDEF', Current);
                    if Pos > 1 then
                        Pos -= 1;
                    exit(CopyStr('ABCDEF', Pos, 1) + '..');
                end;
            'leaves':
                exit('<>' + Current);
            'empty':
                exit('Q');
            'same':
                exit('');
        end;
        Error('APP unknown outcome %1', Outcome);
    end;

    local procedure Cut(Full: Text): Text
    var
        Pos: Integer;
    begin
        Pos := StrPos(Full, 'M:start');
        if Pos = 0 then
            exit('noM ' + Full);
        exit(CopyStr(Full, Pos));
    end;

    local procedure Prep(var P: TestPage "NB SQC List"; ViewMode: Boolean; Moment: Integer; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        Current: Text;
        Value: Text;
        Clearer: Codeunit "NB SQC Clearer";
    begin
        Log.Seed(Src, FGroup, HideA);
        Clearer.SetMoment(Moment, FGroup);
        Log.Clear();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        if TestFilter then
            P.Filter.SetFilter(Grp, 'S');
        Steps(P, Ops);
        Current := P.Tag.Value();
        Value := MeasuredText(Outcome, Current);
        Result := 'at=' + Current + '|v=' + Value;
        P.Measured.SetValue(Value);
        Result += '|log=' + Cut(Log.Take()) + '|cur=' + P.Tag.Value();
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice.
    local procedure Cell(ViewMode: Boolean; Moment: Integer; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        P: TestPage "NB SQC List";
        P2: TestPage "NB SQC List";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Moment, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Moved := P.First();
        Result += '|first=' + Format(Moved, 0, 9) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();
        Log.Clear();

        Prep(P2, ViewMode, Moment, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)

codeunit 50980 "NB SQC Rec Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "NP Observer";
        Log: Codeunit "NB SQO Log Mgt";

    [Test]
    procedure SQ_C_GetRec0_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 3, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetRec0_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 3, 2, 0, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=A|v=<>A|log=M:start A;M:done A;C:B|cur=B|first=true:B:|rows=BCDEF|next=true:C:C:C|next2=true:D:C:D');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetRec2_N_leaves_Edit()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(false, 3, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    [Test]
    procedure SQ_C_GetRec2_N_leaves_View()
    begin
        Observer.Discard();
        Observer.Observe('cell', Cell(true, 3, 2, 2, true, false, '', 'leaves'));
        Observer.Expect('cell', 'at=B|v=<>B|log=M:start B;M:done B;C:C|cur=C|first=true:A:C:A|rows=ACDEF|next=true:D:C:D|next2=true:E:C:E');
        Observer.Verify();
    end;

    local procedure Steps(var P: TestPage "NB SQC Rec List"; Ops: Text)
    var
        Op: Text;
        Dummy: Text;
    begin
        foreach Op in Ops.Split(',') do
            case Op of
                '':
                    ;
                'L':
                    P.Last();
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
                'G':
                    P.GoToKey(3);
                'R':
                    Dummy := P.Tag.Value();
                'X':
                    Log.Clear();
                    'KClear':
                    P.KClear.SetValue('V');
                'A':
                    P.ClearAct.Invoke();
            else
                    Error('APP unknown op %1', Op);
            end;
    end;

    local procedure MeasuredText(Outcome: Text; Current: Text): Text
    var
        Pos: Integer;
    begin
        if Current = '' then
            Current := 'A';
        case Outcome of
            'first':
                exit(Current + '..');
            'later':
                begin
                    Pos := StrPos('ABCDEF', Current);
                    if Pos > 1 then
                        Pos -= 1;
                    exit(CopyStr('ABCDEF', Pos, 1) + '..');
                end;
            'leaves':
                exit('<>' + Current);
            'empty':
                exit('Q');
            'same':
                exit('');
        end;
        Error('APP unknown outcome %1', Outcome);
    end;

    local procedure Cut(Full: Text): Text
    var
        Pos: Integer;
    begin
        Pos := StrPos(Full, 'M:start');
        if Pos = 0 then
            exit('noM ' + Full);
        exit(CopyStr(Full, Pos));
    end;

    local procedure Prep(var P: TestPage "NB SQC Rec List"; ViewMode: Boolean; Moment: Integer; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        Current: Text;
        Value: Text;
        Clearer: Codeunit "NB SQC Clearer";
    begin
        Log.Seed(Src, FGroup, HideA);
        Clearer.SetMoment(Moment, FGroup);
        Log.Clear();
        if ViewMode then
            P.OpenView()
        else
            P.OpenEdit();
        if TestFilter then
            P.Filter.SetFilter(Grp, 'S');
        Steps(P, Ops);
        Current := P.Tag.Value();
        Value := MeasuredText(Outcome, Current);
        Result := 'at=' + Current + '|v=' + Value;
        P.Measured.SetValue(Value);
        Result += '|log=' + Cut(Log.Take()) + '|cur=' + P.Tag.Value();
    end;

    // One cell: two runs of the same steps. Run 1 reads First() with its log and every row; run 2 reads Next twice.
    local procedure Cell(ViewMode: Boolean; Moment: Integer; Src: Integer; FGroup: Integer; HideA: Boolean; TestFilter: Boolean; Ops: Text; Outcome: Text) Result: Text
    var
        P: TestPage "NB SQC Rec List";
        P2: TestPage "NB SQC Rec List";
        Rows: Text;
        Moved: Boolean;
    begin
        Result := Prep(P, ViewMode, Moment, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Moved := P.First();
        Result += '|first=' + Format(Moved, 0, 9) + ':' + P.Tag.Value() + ':' + Log.Take();
        if P.First() then
            repeat
                Rows += P.Tag.Value();
            until not P.Next();
        Result += '|rows=' + Rows;
        P.Close();
        Log.Clear();

        Prep(P2, ViewMode, Moment, Src, FGroup, HideA, TestFilter, Ops, Outcome);
        Log.Clear();
        Moved := P2.Next();
        Result += '|next=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        Moved := P2.Next();
        Result += '|next2=' + Format(Moved, 0, 9) + ':' + P2.Tag.Value() + ':' + Log.Take();
        P2.Close();
    end;
}

// local object: probe shape of its own (row triggers, header controls and source filters vary per cell)
