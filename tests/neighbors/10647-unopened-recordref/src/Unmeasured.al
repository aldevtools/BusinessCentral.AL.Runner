// Shapes no corpus test measures: each keeps main's result (some run, most are refused).
codeunit 50903 "NB Unopened Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure FailedOpen_FindFirst()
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
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNew_FindFirst()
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
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedOpenZero_FindFirst()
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
        R.Open(50900); R.Close(); R.Open(0);
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTwice_FindFirst()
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
        R.Open(50900); R.Close(); R.Close();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTemporary_FindFirst()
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
        R.Open(50900, true); R.Close();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedMissedGet_FindFirst()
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
        R.Open(50900); R.Close(); Row.Id := 7; Id := Row.RecordId(); B := R.Get(Id);
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroClosed_FindFirst()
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
        R.Open(0); R.Close();
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_FindFirst()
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
        R.Open(0, true);
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_FindFirst()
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
        R.Open(0, false);
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_FindFirst()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_FindLast()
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
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure BlankGet_FindLast()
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
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNew_FindLast()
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
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure BlankGet_KeyIndex()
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
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure FailedOpen_Duplicate()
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
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNew_Duplicate()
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
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZero_Duplicate()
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
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedOpenZero_Duplicate()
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
        R.Open(50900); R.Close(); R.Open(0);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTwice_Duplicate()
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
        R.Open(50900); R.Close(); R.Close();
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTemporary_Duplicate()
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
        R.Open(50900, true); R.Close();
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedMissedGet_Duplicate()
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
        R.Open(50900); R.Close(); Row.Id := 7; Id := Row.RecordId(); B := R.Get(Id);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure Cleared_Duplicate()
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
        R.Open(50900); Clear(R);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroClosed_Duplicate()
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
        R.Open(0); R.Close();
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedOpenZero_KeyIndex()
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
        R.Open(50900); R.Close(); R.Open(0);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTwice_KeyIndex()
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
        R.Open(50900); R.Close(); R.Close();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedTemporary_KeyIndex()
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
        R.Open(50900, true); R.Close();
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedMissedGet_KeyIndex()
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
        R.Open(50900); R.Close(); Row.Id := 7; Id := Row.RecordId(); B := R.Get(Id);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_MarkSet()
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
        asserterror begin R.Mark(true); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_MarkedOnlySet()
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
        asserterror begin R.MarkedOnly(true); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_FilterGroupOther()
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
        asserterror begin R.FilterGroup(0); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_AddLoadFieldsTwo()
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
        asserterror begin R.AddLoadFields(1, 2); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_KeyIndexTwo()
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
        asserterror begin K := R.KeyIndex(2); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_FindFirstStatement()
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
        asserterror begin R.FindFirst(); end;
        NotOpen();
    end;

    [Test]
    procedure Closed_Ascending()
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
        asserterror begin B := R.Ascending(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZero_FindSet()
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
        asserterror begin B := R.FindSet(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_Duplicate()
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
        R.Open(0, true);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_ClearMarks()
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
        R.Open(0, true);
        asserterror begin R.ClearMarks(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_AddLoadFields()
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
        R.Open(0, true);
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_FilterGroupGet()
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
        R.Open(0, true);
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_FilterGroupSet()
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
        R.Open(0, true);
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_MarkedOnly()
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
        R.Open(0, true);
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_Mark()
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
        R.Open(0, true);
        asserterror begin B := R.Mark(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_HasFilter()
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
        R.Open(0, true);
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_SetRecFilter()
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
        R.Open(0, true);
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_SetLoadFields()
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
        R.Open(0, true);
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_ReadPermission()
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
        R.Open(0, true);
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_KeyIndex()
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
        R.Open(0, true);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroTemp_FindLast()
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
        R.Open(0, true);
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroTemp_KeyIndex()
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
        R.Close(); R.Open(0, true);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroTemp_Duplicate()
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
        R.Close(); R.Open(0, true);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_Duplicate()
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
        R.Open(0, false);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_ClearMarks()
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
        R.Open(0, false);
        asserterror begin R.ClearMarks(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_AddLoadFields()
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
        R.Open(0, false);
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_FilterGroupGet()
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
        R.Open(0, false);
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_FilterGroupSet()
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
        R.Open(0, false);
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_MarkedOnly()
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
        R.Open(0, false);
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_Mark()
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
        R.Open(0, false);
        asserterror begin B := R.Mark(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_HasFilter()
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
        R.Open(0, false);
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_SetRecFilter()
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
        R.Open(0, false);
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_SetLoadFields()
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
        R.Open(0, false);
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_ReadPermission()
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
        R.Open(0, false);
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_KeyIndex()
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
        R.Open(0, false);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroFalse_FindLast()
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
        R.Open(0, false);
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroFalse_KeyIndex()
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
        R.Close(); R.Open(0, false);
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroFalse_Duplicate()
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
        R.Close(); R.Open(0, false);
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_Duplicate()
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
        R.Open(0, false, CompanyName());
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_ClearMarks()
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
        R.Open(0, false, CompanyName());
        asserterror begin R.ClearMarks(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_AddLoadFields()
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
        R.Open(0, false, CompanyName());
        asserterror begin R.AddLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_FilterGroupGet()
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
        R.Open(0, false, CompanyName());
        asserterror begin N := R.FilterGroup(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_FilterGroupSet()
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
        R.Open(0, false, CompanyName());
        asserterror begin R.FilterGroup(2); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_MarkedOnly()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.MarkedOnly(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_Mark()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.Mark(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_HasFilter()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.HasFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_SetRecFilter()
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
        R.Open(0, false, CompanyName());
        asserterror begin R.SetRecFilter(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_SetLoadFields()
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
        R.Open(0, false, CompanyName());
        asserterror begin R.SetLoadFields(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_ReadPermission()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.ReadPermission(); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_KeyIndex()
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
        R.Open(0, false, CompanyName());
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure OpenZeroCompany_FindLast()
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
        R.Open(0, false, CompanyName());
        asserterror begin B := R.FindLast(); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroCompany_KeyIndex()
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
        R.Close(); R.Open(0, false, CompanyName());
        asserterror begin K := R.KeyIndex(1); end;
        NotOpen();
    end;

    [Test]
    procedure ClosedNewOpenZeroCompany_Duplicate()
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
        R.Close(); R.Open(0, false, CompanyName());
        asserterror begin R2 := R.Duplicate(); end;
        NotOpen();
    end;

    local procedure NotOpen()
    begin
        if (GetLastErrorText() <> 'The record is not open.') or (GetLastErrorCode() <> 'RecordNotOpened') then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
        ClearLastError();
    end;
}
