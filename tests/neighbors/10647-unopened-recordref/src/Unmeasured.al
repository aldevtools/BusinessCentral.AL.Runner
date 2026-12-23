// Shapes no corpus test measures: each keeps main's result (FindFirst runs, the others are refused).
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

    local procedure NotOpen()
    begin
        if (GetLastErrorText() <> 'The record is not open.') or (GetLastErrorCode() <> 'RecordNotOpened') then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
        ClearLastError();
    end;
}
