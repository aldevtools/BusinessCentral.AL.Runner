// The measured states and members, and the same from other callers and carriers.
codeunit 50902 "NB Unopened Measured"
{
    Subtype = Test;

    var
        G: RecordRef;

    // First: after a refused test a pass is flagged.
    [Test]
    procedure Reopened_MembersWork()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close(); R.Open(50900);
        R.ClearMarks();
        R.FilterGroup(2);
        R2 := R.Duplicate();
        K := R2.KeyIndex(1);
        if (R2.Number() <> 50900) or (R2.FilterGroup() <> 2) or (K.FieldCount() <> 1) then
            Error('reopened: %1 %2', R2.Number(), R2.FilterGroup());
    end;

    [Test]
    procedure Fresh_RowMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
        asserterror begin R.ClearMarks(); end;
        NotOpen();
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
        asserterror begin B := R.Mark(); end;
        NotOpen();
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZero_RowMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(0);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
        asserterror begin R.ClearMarks(); end;
        NotOpen();
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
        asserterror begin B := R.Mark(); end;
        NotOpen();
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure BlankGet_RowMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        B := R.Get(Id);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
        asserterror begin R.ClearMarks(); end;
        NotOpen();
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
        asserterror begin B := R.Mark(); end;
        NotOpen();
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure MissedGet_RowMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        Row.Id := 7; Id := Row.RecordId(); B := R.Get(Id);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
        asserterror begin R.ClearMarks(); end;
        NotOpen();
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
        asserterror begin B := R.Mark(); end;
        NotOpen();
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_RowMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close();
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
        asserterror begin R.ClearMarks(); end;
        NotOpen();
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
        asserterror begin B := R.Mark(); end;
        NotOpen();
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure FailedOpen_AfterMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        asserterror R.Open(99999999);
        asserterror begin B := R.FindLast(); end;
        NotOpen();
        asserterror begin T := R.GetFilters(); end;
        NotOpen();
        asserterror begin N := R.Next(); end;
        NotOpen();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure MissedGet_AfterMembers()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        Row.Id := 7; Id := Row.RecordId(); B := R.Get(Id);
        asserterror begin B := R.FindLast(); end;
        NotOpen();
        asserterror begin T := R.GetFilters(); end;
        NotOpen();
        asserterror begin N := R.Next(); end;
        NotOpen();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_KeyIndex()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNew_KeyIndex()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Close();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZero_KeyIndex()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Close(); R.Open(0);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InATryFunctionWhoseResultIsUsed()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close();
        if TryDuplicate(R) then Error('no error');
        NotOpen();
    end;

    [Test]
    procedure Closed_InAVarParameter()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close();
        asserterror begin ByVar(R); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InAByValueParameter()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        R.Open(50900); R.Close();
        asserterror begin ByValue(R); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InTheCallee()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        CloseIt(R);
        asserterror begin R.ClearMarks(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InAnArrayElement()
    var
        A: array[2] of RecordRef;
        R2: RecordRef;
    begin
        A[2].Open(50900); A[2].Close();
        asserterror begin R2 := A[2].Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InAGlobal()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        G.Open(50900); G.Close();
        asserterror begin G.ClearMarks(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_InASubscriber()
    var
        Pub: Codeunit "NB Pub";
    begin
        
        asserterror begin Pub.OnAsk(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_AfterAFoundRow()
    var
        R: RecordRef;
        R2: RecordRef;
        K: KeyRef;
        Row: Record "NB Row";
        Id: RecordId;
        B: Boolean;
        N: Integer;
        T: Text;
    begin
        Row.Id := 1; Row.Insert(); R.Open(50900); R.SetRecFilter(); B := R.FindLast(); R.Close();
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [TryFunction]
    local procedure TryDuplicate(var R: RecordRef)
    var
        R2: RecordRef;
    begin
        R2 := R.Duplicate();
    end;

    local procedure ByVar(var R: RecordRef)
    begin
        R.ClearMarks();
    end;

    local procedure ByValue(R: RecordRef)
    begin
        R.ClearMarks();
    end;

    local procedure CloseIt(var R: RecordRef)
    begin
        R.Open(50900);
        R.Close();
    end;

    local procedure NotOpen()
    begin
        if (GetLastErrorText() <> 'The record is not open.') or (GetLastErrorCode() <> 'RecordNotOpened') then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
        ClearLastError();
    end;
}
