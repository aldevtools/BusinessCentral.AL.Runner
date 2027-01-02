// The key text of `Evaluate(RecordId, ...)` (al-vm `recordid_key_values.rs`): blanks around a value, and key layouts besides the pinned ones.

enum 50130 "NBR Kind"
{
    value(0; Alpha) { }
    value(1; Beta) { }
}

table 50130 "NBR Int Text"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Integer) { }
        field(2; F2; Text[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50131 "NBR Code Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Integer) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50132 "NBR Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Integer) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50133 "NBR Three Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Integer) { }
        field(2; F2; Integer) { }
        field(3; F3; Integer) { }
    }
    keys { key(PK; F1, F2, F3) { Clustered = true; } }
}

table 50134 "NBR Code Boolean Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Boolean) { }
        field(3; F3; Integer) { }
    }
    keys { key(PK; F1, F2, F3) { Clustered = true; } }
}

table 50135 "NBR Three Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Code[20]) { }
        field(3; F3; Code[20]) { }
    }
    keys { key(PK; F1, F2, F3) { Clustered = true; } }
}

table 50136 "NBR Enum Code Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Enum "NBR Kind") { }
        field(2; F2; Code[20]) { }
        field(3; F3; Integer) { }
    }
    keys { key(PK; F1, F2, F3) { Clustered = true; } }
}

table 50137 "NBR Caption Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'First,Second'; }
        field(2; F2; Integer) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50138 "NBR Date Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Date) { }
        field(2; F2; Code[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50139 "NBR Opt"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = Alpha,Beta; }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50140 "NBR Bool"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Boolean) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50141 "NBR Code Text"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
        field(2; F2; Text[20]) { }
    }
    keys { key(PK; F1, F2) { Clustered = true; } }
}

table 50142 "NBR Opt Caption"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'First,Second'; }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50143 "NBR Opt Swapped"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'Beta,Alpha'; }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50144 "NBR Opt Blank"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Option) { OptionMembers = " ",Alpha,Beta; }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

table 50145 "NBR Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; F1; Code[20]) { }
    }
    keys { key(PK; F1) { Clustered = true; } }
}

codeunit 50140 "NBR Key Kept"
{
    Subtype = Test;

    [Test]
    procedure Number_IntText_BadInteger_False()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50130: abc,A') then
            Error('evaluated');
    end;

    [Test]
    procedure Number_IntText_BadInteger_Statement()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, '50130: abc,A');
    end;

    [Test]
    procedure Number_IntText_OpenQuote_Text()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, '50130: 5,"A') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "50130: 5,"A" can''t be evaluated into type RecordID.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Number_CodeInt_BlankInteger_False()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50131: A, ') then
            Error('evaluated');
    end;

    [Test]
    procedure Number_Int_BlankBefore()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50132:  5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int: 5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_Int_BlankBefore()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int:  5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int: 5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_ThreeInt()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Three Int: 1,2,3') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Int: 1,2,3' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_ThreeInt()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50133: 1,2,3') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Int: 1,2,3' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_ThreeInt_BadInteger()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Three Int: 1,x,3') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "x" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_ThreeCode()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Three Code: A,B,C') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Code: A,B,C' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_EnumCodeInt()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Enum Code Int: Beta,A,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Enum Code Int: Beta,A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeInt_BlankBeforeCode()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Int:  A ,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_Unmeasured_BadInteger_False()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50134: A,Yes,x') then
            Error('evaluated');
    end;

    [Test]
    procedure Number_ThreeCode_TooMany_False()
    var
        R: RecordId;
    begin
        if Evaluate(R, '50135: A,B,C,D') then
            Error('evaluated');
    end;

    [Test]
    procedure Number_DateCode_Blanks()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50138:  2024-01-02 , A ') then
            Error('not evaluated');
        if Format(R) <> 'NBR Date Code: 01/02/24,A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_IntText_OnlyBlanks()
    // No test measures it: main's answer is kept.
    var
        R: RecordId;
    begin
        if Evaluate(R, '50130:   ') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_Opt_QuotedBlanks_Rejected()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Opt: " abc "') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_Opt_QuotedBlanks_Member()
    var
        R: RecordId;
    begin
        ClearLastError();
        if not Evaluate(R, 'NBR Opt: " Beta "') then
            Error('not evaluated');
        if Format(R) <> 'NBR Opt: Beta' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_Int_QuotedBlanks()
    var
        R: RecordId;
    begin
        ClearLastError();
        if not Evaluate(R, 'NBR Int: " 5 "') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int: 5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_IntText_OnlyBlanks()
    var
        R: RecordId;
    begin
        ClearLastError();
        // No test measures blanks alone for a key of two fields: main's answer is kept.
        if Evaluate(R, 'NBR Int Text:   ') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_ThreeInt_Tab()
    var
        R: RecordId;
        T: Char;
    begin
        T := 9;
        if not Evaluate(R, 'NBR Three Int: 1,' + Format(T) + '2,3') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Int: 1,2,3' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeText_TwoCommas()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Text: A,,') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Text: A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_CodeText_TwoCommas()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50141: A,,') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Text: A' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeText_OnlyCommas()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Text: ,,') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Text: ""' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_OptSwapped_Blanks_Member()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Opt Swapped:  Beta') then
            Error('not evaluated');
        if Format(R) <> 'NBR Opt Swapped: Beta' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_OptBlank_Tab()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Opt Blank: ' + Tab() + '') then
            Error('not evaluated');
        if Format(R) <> 'NBR Opt Blank' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_OptBlank_NoBreakSpace()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Opt Blank: ' + NoBreakSpace() + '') then
            Error('not evaluated');
        if Format(R) <> 'NBR Opt Blank' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeInt_BlankAfterQuote_OpenQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Code Int: "A" ,"5') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_CodeInt_BlankAfterQuote_TooMany()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Code Int: "A" ,5,C') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_OptCaption_BlankAfterQuote()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt Caption: "First" ') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_OptCaption_QuotedBlanks_Text()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt Caption: " Gamma "') then
            Error('evaluated');
        if GetLastErrorText() <> '''Gamma'' is not an option. The existing options are: First,Second' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_OptBlank_QuotedBlanks_Text()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt Blank: " Gamma "') then
            Error('evaluated');
        if GetLastErrorText() <> '''Gamma'' is not an option. The existing options are:  ,Alpha,Beta' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_Opt_QuotedNoBreakSpace_Text()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt: "' + NoBreakSpace() + 'Gamma"') then
            Error('evaluated');
        if GetLastErrorText() <> '''Gamma'' is not an option. The existing options are: Alpha,Beta' then
            Error('got [%1]', GetLastErrorText());
    end;

    local procedure Tab(): Text
    begin
        exit(Character(9));
    end;

    local procedure NoBreakSpace(): Text
    begin
        exit(Character(160));
    end;

    local procedure Character(Number: Integer): Text
    var
        C: Char;
    begin
        C := Number;
        exit(Format(C));
    end;
}

codeunit 50141 "NBR Key New"
{
    Subtype = Test;

    [Test]
    procedure Number_IntText()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50130: 5,ab') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int Text: 5,ab' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_IntText()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int Text: 5,ab') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int Text: 5,ab' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_IntText_Number9()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int Text: 5,ab', 9) then
            Error('not evaluated');
        if Format(R) <> 'NBR Int Text: 5,ab' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Number_IntText_BadInteger_Text()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, '50130: abc,A') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "abc" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Number_IntText_BadInteger_StatementText()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, '50130: abc,A');
        if GetLastErrorText() <> 'The value "abc" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_IntText_OpenQuote_Statement()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, 'NBR Int Text: 5,"A');
        if GetLastErrorText() <> 'The value "NBR Int Text: 5,"A" can''t be evaluated into type RecordID.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_ThreeInt_EmptyMiddle()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Three Int: 1,,3') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_ThreeInt_TrailingComma()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Three Int: 1,2,3,') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Int: 1,2,3' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeInt_BlankInteger_Statement()
    var
        R: RecordId;
    begin
        asserterror Evaluate(R, 'NBR Code Int: A, ');
        if GetLastErrorText() <> 'The value "" can''t be evaluated into type Integer.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Number_CodeInt_BlankBeforeQuote()
    var
        R: RecordId;
    begin
        if not Evaluate(R, '50131: A, "5"') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_ThreeCode_EmptyFirst()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Three Code: ,B,C') then
            Error('not evaluated');
        if Format(R) <> 'NBR Three Code: "",B,C' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_IntText_Number1()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Int Text: 5,ab', 1) then
            Error('not evaluated');
        if Format(R) <> 'NBR Int Text: 5,ab' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CodeInt_TabBeforeQuote()
    var
        R: RecordId;
        T: Char;
    begin
        T := 9;
        if not Evaluate(R, 'NBR Code Int: A,' + Format(T) + '"5"') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Int: A,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_Int_OnlyBlanks()
    var
        R: RecordId;
    begin
        ClearLastError();
        if not Evaluate(R, 'NBR Int:   ') then
            Error('not evaluated');
        if Format(R) <> 'NBR Int' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_Opt_QuotedBlanks_Text()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Opt: " abc "') then
            Error('evaluated');
        if GetLastErrorText() <> ''' abc '' is not an option. The existing options are: Alpha,Beta' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_Bool_QuotedBlanks_Text()
    var
        R: RecordId;
    begin
        ClearLastError();
        if Evaluate(R, 'NBR Bool: " abc "') then
            Error('evaluated');
        if GetLastErrorText() <> 'The value "abc" can''t be evaluated into type Boolean.' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Name_Code_OnlySpaces()
    // Pinned: corpus:"LT N582 RecordId Text"/N582_Evaluate_RecordId_BlanksAroundCodeKey.
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code:   ') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code' then
            Error('got [%1]', Format(R));
    end;
}

codeunit 50142 "NBR Key Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure Name_CodeBooleanInt()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Code Boolean Int: A,Yes,5') then
            Error('not evaluated');
        if Format(R) <> 'NBR Code Boolean Int: A,Yes,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_CaptionInt_Blanks()
    var
        R: RecordId;
    begin
        if not Evaluate(R, 'NBR Caption Int:  First , 5 ') then
            Error('not evaluated');
        if Format(R) <> 'NBR Caption Int: First,5' then
            Error('got [%1]', Format(R));
    end;

    [Test]
    procedure Name_OptCaption_Blanks_OtherCase()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt Caption:  second') then
            Error('evaluated');
    end;

    [Test]
    procedure Name_OptCaption_Blanks_Caption()
    var
        R: RecordId;
    begin
        if Evaluate(R, 'NBR Opt Caption:  Second') then
            Error('evaluated');
    end;
}
