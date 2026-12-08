// Review round 4 of the step 3 reach marks, and the redesign it led to: every write joins its marks into the target.
// A record assignment copies only the fields: the target keeps its filters, key and marks
// (codeunits/procedures/P69ProcResultField.al:389), so the kept view's marks must stay. Page.RunModal(Id, Rec) hands
// the lookup row back into the record it takes by value (pages/run-modal/PageRunModalRecAfterClose.al:138-143), so a builtin's
// by-value record takes the call's marks. RR4 Row's V is marked by install code in My Company that read User Login
// there; Num and N are Integer fields, so no length check takes part.
table 53190 "RR4 Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 53191 "RR4 Buf"
{
    TableType = Temporary;
    fields
    {
        field(1; K; Integer) { }
        field(2; Num; Integer) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 53192 "RR4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "RR4 Row";
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        if R.Insert() then;
    end;
}

page 53193 "RR4 Row List"
{
    PageType = List;
    SourceTable = "RR4 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(K; Rec.K) { }
                field(V; Rec.V) { }
            }
        }
    }
}

codeunit 53194 "RR4 Tests"
{
    Subtype = Test;

    local procedure Open(var R: Record "RR4 Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    local procedure GetRec(): Record "RR4 Buf"
    var
        B: Record "RR4 Buf";
    begin
        B.Num := 1;
        exit(B);
    end;

    // A: an assignment keeps the target's filters (codeunits/procedures/P69ProcResultField.al:389).
    [Test]
    procedure A_AssignKeepsTargetFilter_Jump()
    var
        R: Record "RR4 Row";
        Source: Record "RR4 Buf";
        Target: Record "RR4 Buf";
    begin
        Open(R);
        Target.SetRange(Num, StrLen(R.V));
        Source.Num := 1;
        Target := Source;
        if Target.GetFilter(Num) <> '' then
            exit;
    end;

    // A0 control: no assignment.
    [Test]
    procedure A0_TargetFilterNoAssign_Jump()
    var
        R: Record "RR4 Row";
        Target: Record "RR4 Buf";
    begin
        Open(R);
        Target.SetRange(Num, StrLen(R.V));
        if Target.GetFilter(Num) <> '' then
            exit;
    end;

    // A1: A, and the kept filter and the copied field shown by value.
    [Test]
    procedure A1_AssignKeepsTargetFilter_Value()
    var
        R: Record "RR4 Row";
        Source: Record "RR4 Buf";
        Target: Record "RR4 Buf";
    begin
        Open(R);
        Target.SetRange(Num, StrLen(R.V));
        Source.Num := 1;
        Target := Source;
        if Target.GetFilter(Num) = '' then
            Error('filter lost');
        if Target.Num <> 1 then
            Error('fields not copied');
    end;

    // A2: a procedure's returned record into a filtered target, the P69 shape.
    [Test]
    procedure A2_ProcResultIntoFilteredTarget_Jump()
    var
        R: Record "RR4 Row";
        Target: Record "RR4 Buf";
    begin
        Open(R);
        Target.SetRange(Num, StrLen(R.V));
        Target := GetRec();
        if Target.GetFilter(Num) <> '' then
            exit;
    end;

    // S1: a scalar variable joins too: its earlier marked value stays on it after a constant store.
    [Test]
    procedure S1_IntegerReassigned_Jump()
    var
        R: Record "RR4 Row";
        X: Integer;
    begin
        Open(R);
        X := StrLen(R.V);
        X := 5;
        if X = 5 then
            exit;
    end;

    // S2: S1 with a Text variable (a store that goes through the general store path).
    [Test]
    procedure S2_TextReassigned_Jump()
    var
        R: Record "RR4 Row";
        T: Text;
    begin
        Open(R);
        T := R.V;
        T := 'a';
        if T = 'a' then
            exit;
    end;

    // S0 control: another variable takes the constant; the marks stay on the variable that took them.
    [Test]
    procedure S0_OtherVariable_Clean()
    var
        R: Record "RR4 Row";
        X: Integer;
        Y: Integer;
    begin
        Open(R);
        X := StrLen(R.V);
        Y := 5;
        if Y = 5 then
            exit;
    end;

    // B: Page.RunModal(Id, Rec) hands the lookup row back into the by-value Rec.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B_RunModalHandBackMarkedRow_Jump()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Target: Record "RR4 IntRow";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        A := Page.RunModal(Page::"RR4 IntRow List", Target);
        if Target.N > 0 then
            exit;
    end;

    // B0 control: the marked row reaches Target through Page.GetRecord.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B0_GetRecordMarkedRow_Jump()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Target: Record "RR4 IntRow";
        P: Page "RR4 IntRow List";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        P.LookupMode(true);
        A := P.RunModal();
        P.GetRecord(Target);
        if Target.N > 0 then
            exit;
    end;

    // B1: as B, no read of Target.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B1_RunModalNoRead()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Target: Record "RR4 IntRow";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        A := Page.RunModal(Page::"RR4 IntRow List", Target);
    end;

    // B2 control: only the insert.
    [Test]
    procedure B2_InsertOnly()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
    end;

    // B3 control: the row read back directly (row marks).
    [Test]
    procedure B3_InsertThenFind_Jump()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Row3: Record "RR4 IntRow";
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        Ok := Row3.FindFirst();
        if Row3.N > 0 then
            exit;
    end;

    // B4: B, and the hand-back shown by value.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B4_RunModalHandBack_Value()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Target: Record "RR4 IntRow";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        A := Page.RunModal(Page::"RR4 IntRow List", Target);
        if Target.N = 0 then
            Error('not handed back');
    end;

    // B5 control: the action of B decides the jump.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B5_RunModalAction_Jump()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        Target: Record "RR4 IntRow";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        A := Page.RunModal(Page::"RR4 IntRow List", Target);
        if A = Action::LookupOK then
            exit;
    end;

    // B6 control: a page variable's RunModal, the action decides the jump.
    [Test]
    [HandlerFunctions('PickC')]
    procedure B6_PageVarRunModalAction_Jump()
    var
        R: Record "RR4 Row";
        Row2: Record "RR4 IntRow";
        P: Page "RR4 IntRow List";
        A: Action;
        Ok: Boolean;
    begin
        Open(R);
        Row2.K := 'C';
        Row2.N := StrLen(R.V);
        Ok := Row2.Insert();
        P.LookupMode(true);
        A := P.RunModal();
        if A = Action::LookupOK then
            exit;
    end;

    [ModalPageHandler]
    procedure PickC(var P: TestPage "RR4 IntRow List")
    begin
        P.GoToKey('C');
        P.OK().Invoke();
    end;
}

table 53195 "RR4 IntRow"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

page 53196 "RR4 IntRow List"
{
    PageType = List;
    SourceTable = "RR4 IntRow";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(K; Rec.K) { }
                field(N; Rec.N) { }
            }
        }
    }
}

// A global target: the test codeunit's global keeps its filters through the assignment, and a global scalar keeps the
// marks of an earlier test's value after a later test stores a constant (a global keeps its marks while its instance
// lives).
codeunit 53197 "RR4 Global Tests"
{
    Subtype = Test;

    var
        GTarget: Record "RR4 Buf";
        G: Integer;

    local procedure Open(var R: Record "RR4 Row")
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
    end;

    [Test]
    procedure A3_GlobalAssignKeepsFilter_Jump()
    var
        R: Record "RR4 Row";
        Source: Record "RR4 Buf";
    begin
        Open(R);
        GTarget.SetRange(Num, StrLen(R.V));
        Source.Num := 1;
        GTarget := Source;
        if GTarget.GetFilter(Num) <> '' then
            exit;
    end;

    [Test]
    procedure G1_GlobalScalar_SetInFirstTest()
    var
        R: Record "RR4 Row";
    begin
        Open(R);
        G := StrLen(R.V);
    end;

    [Test]
    procedure G2_GlobalScalar_ReassignedInSecondTest()
    begin
        G := 5;
        if G = 5 then
            exit;
    end;
}
