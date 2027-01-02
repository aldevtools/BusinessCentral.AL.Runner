// How SetView reads a view: the cells of the corpus codeunit "REC SetView Rule Tests" next to the pinned ones, one test codeunit per view,
// each on a Record, a RecordRef and both of a temporary Record. The expected values are what a local Business Central gave.
table 50170 "SVM Kinds Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; Amount; Integer) { }
        field(4; Region; Code[10]) { Caption = 'Area'; }
        field(6; "Unit Cost (LCY)"; Decimal) { }
        field(7; Status; Option) { OptionMembers = Open,Released; }
        field(8; "Posted On"; Date) { }
        field(9; Price; Decimal) { }
        field(10; Open; Boolean) { }
        field(11; Name; Text[30]) { }
        field(12; Qty; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("SVM Kinds Row" where("Customer No." = field("Customer No.")));
        }
        field(13; "Row Filter"; Code[20]) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByCustomer; "Customer No.") { }
    }
}

tableextension 50171 "SVM Kinds Row Ext" extends "SVM Kinds Row"
{
    fields
    {
        field(50171; "Ext Value"; Code[20]) { }
    }
}

table 50172 "SVM Names Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(30; CustomerGroup; Code[20]) { }
        field(29; "Customer No."; Code[20]) { }
        field(3; Zip; Code[20]) { Caption = 'Town'; }
        field(4; "Town Code"; Code[20]) { }
        field(5; Debtor; Code[20]) { CaptionML = ENU = 'Customer Ref', DEU = 'Debitor'; }
        field(6; "Time Zone"; Code[20]) { }
        field(7; Number; Code[20]) { CaptionML = ENU = 'Number', DEU = 'Zahl'; }
        field(8; Vendor; Code[20]) { Caption = 'Supplier'; }
        field(9; Buyer; Code[20]) { CaptionML = ENU = 'Buyer Ref', FRA = 'Acheteur', DAN = 'Indkøber'; }
        field(10; State; Option) { OptionMembers = Open,"Paid?","A*","@x"; }
        field(15; "Abc One"; Code[20]) { }
        field(13; "Abc Two"; Code[20]) { }
        field(14; Xa; Code[20]) { Caption = 'Abd B'; }
        field(12; Xb; Code[20]) { Caption = 'Abd A'; }
        field(11; Xc; Code[20]) { Caption = 'Abe Base'; }
    }

    keys
    {
        key(PK; CustomerGroup) { Clustered = true; }
    }
}

tableextension 50173 "SVM Names Row Ext" extends "SVM Names Row"
{
    fields
    {
        field(50176; "Abf Ext"; Code[20]) { }
        field(50175; "Abf Low"; Code[20]) { }
        field(50174; "Abe Ext"; Code[20]) { }
        field(50173; "Abc Ext"; Code[20]) { }
    }
}

table 50174 "SVM Digits Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; Field2; Code[20]) { }
        field(4; Amount; Integer) { }
        field(5; Region; Code[10]) { Caption = 'Area'; }
        field(6; "5"; Code[20]) { }
        field(7; "Field 8"; Code[20]) { }
        field(8; Name; Code[20]) { }
        field(9; Field99; Code[20]) { }
        field(10; "77"; Code[20]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByRegion; Region, "Code") { }
        key(ByCustomer; "Customer No.", Region) { }
        key(ByAmount; Amount, Region, "Customer No.") { }
    }
}

codeunit 50174 "SVM Rule Helper"
{
    var
        SessionLanguage: Integer;
        LanguageBefore: Integer;
        ViewBefore: Text;

    procedure Start(Language: Integer)
    var
        KindsRow: Record "SVM Kinds Row";
        NamesRow: Record "SVM Names Row";
    begin
        KindsRow.DeleteAll();
        NamesRow.DeleteAll();
        SessionLanguage := Language;
        ViewBefore := 'WHERE(Amount=FILTER(2))';
        LanguageBefore := GlobalLanguage();
    end;

    // The one expected result of `View` on the four receivers of a table with a field of every type.
    procedure CheckKinds(View: Text; Expected: Text)
    var
        Row: Record "SVM Kinds Row";
        TempRow: Record "SVM Kinds Row" temporary;
        Ref: RecordRef;
    begin
        SeedKinds(Row);
        SeedKinds(TempRow);
        Commit();
        asserterror SetKindsView(Row, View);
        Check('Record', View, Raised(View) + ShownKinds(Row), Expected);
        Ref.GetTable(Row);
        Ref.SetView('WHERE(Customer No.=FILTER(C2))');
        asserterror SetRefView(Ref, View);
        Check('RecordRef', View, Raised(View) + ShownRef(Ref), Expected);
        asserterror SetKindsView(TempRow, View);
        Check('temporary Record', View, Raised(View) + ShownKinds(TempRow), Expected);
        Clear(Ref);
        Ref.GetTable(TempRow);
        Ref.SetView('WHERE(Customer No.=FILTER(C2))');
        asserterror SetRefView(Ref, View);
        Check('temporary RecordRef', View, Raised(View) + ShownRef(Ref), Expected);
    end;

    // The same on a table with names and captions that start alike.
    procedure CheckNames(View: Text; Expected: Text)
    var
        Row: Record "SVM Names Row";
        TempRow: Record "SVM Names Row" temporary;
        Ref: RecordRef;
    begin
        SeedNames(Row);
        SeedNames(TempRow);
        Commit();
        asserterror SetNamesView(Row, View);
        Check('Record', View, Raised(View) + ShownNames(Row), Expected);
        Ref.GetTable(Row);
        Ref.SetView('WHERE(CustomerGroup=FILTER(2))');
        asserterror SetRefView(Ref, View);
        Check('RecordRef', View, Raised(View) + ShownRef(Ref), Expected);
        asserterror SetNamesView(TempRow, View);
        Check('temporary Record', View, Raised(View) + ShownNames(TempRow), Expected);
        Clear(Ref);
        Ref.GetTable(TempRow);
        Ref.SetView('WHERE(CustomerGroup=FILTER(2))');
        asserterror SetRefView(Ref, View);
        Check('temporary RecordRef', View, Raised(View) + ShownRef(Ref), Expected);
    end;

    local procedure Check(Receiver: Text; View: Text; Actual: Text; Expected: Text)
    begin
        Actual := Actual.Replace(CrLf(), '\r\n');
        if Actual <> Expected then
            Error('%1 %2: expected [%3], got [%4]', Receiver, View, Expected, Actual);
    end;

    local procedure CrLf() Result: Text[2]
    begin
        Result[1] := 13;
        Result[2] := 10;
    end;

    // The three calls set the language of the test and end with an error of their own, so that a call that raises and one that does not are read alike.
    local procedure SetKindsView(var Row: Record "SVM Kinds Row"; View: Text)
    begin
        if SessionLanguage <> 0 then
            GlobalLanguage(SessionLanguage);
        Row.SetView(View);
        Error('no error');
    end;

    local procedure SetNamesView(var Row: Record "SVM Names Row"; View: Text)
    begin
        if SessionLanguage <> 0 then
            GlobalLanguage(SessionLanguage);
        Row.SetView(View);
        Error('no error');
    end;

    local procedure SetRefView(var Ref: RecordRef; View: Text)
    begin
        if SessionLanguage <> 0 then
            GlobalLanguage(SessionLanguage);
        Ref.SetView(View);
        Error('no error');
    end;

    // The error, with <view> for the text of the view, or nothing where SetView did not raise.
    local procedure Raised(View: Text) Result: Text
    begin
        GlobalLanguage(LanguageBefore);
        if GetLastErrorText() = 'no error' then
            exit('');
        exit(GetLastErrorCode() + ': ' + GetLastErrorText().Replace(View, '<view>') + ' | ');
    end;

    local procedure ShownKinds(var Row: Record "SVM Kinds Row") Result: Text
    begin
        Result := Row.GetView() + ' | ' + Row.GetFilters() + ' | ' + Format(Row.Count());
        if Row.FindFirst() then
            Result += Row.Code;
    end;

    local procedure ShownNames(var Row: Record "SVM Names Row") Result: Text
    begin
        Result := Row.GetView() + ' | ' + Row.GetFilters() + ' | ' + Format(Row.Count());
        if Row.FindFirst() then
            Result += Row.CustomerGroup;
    end;

    local procedure ShownRef(var Ref: RecordRef) Result: Text
    begin
        Result := Ref.GetView() + ' | ' + Ref.GetFilters() + ' | ' + Format(Ref.Count());
        if Ref.FindFirst() then
            Result += Format(Ref.FieldIndex(1).Value());
    end;

    local procedure SeedKinds(var Row: Record "SVM Kinds Row")
    begin
        Row.Reset();
        Row.DeleteAll();
        AddKinds(Row, 'A', 'C1', 1, 'N');
        AddKinds(Row, 'B', 'C2', 2, 'S');
        AddKinds(Row, 'C', 'C1', 0, 'N');
        AddKinds(Row, 'D', 'C1', 4, 'S');
        Row.SetRange("Customer No.", 'C2');
    end;

    local procedure AddKinds(var Row: Record "SVM Kinds Row"; NewCode: Code[20]; CustomerNo: Code[20]; Amount: Integer; Region: Code[10])
    begin
        Row.Init();
        Row.Code := NewCode;
        Row."Customer No." := CustomerNo;
        Row.Amount := Amount;
        Row.Region := Region;
        Row."Ext Value" := CustomerNo;
        Row.Insert();
    end;

    local procedure SeedNames(var Row: Record "SVM Names Row")
    begin
        Row.Reset();
        Row.DeleteAll();
        Row.Init();
        Row.CustomerGroup := '1';
        Row.Zip := '8';
        Row.Insert();
        Row.CustomerGroup := '2';
        Row."Customer No." := '1';
        Row.Insert();
        Row.CustomerGroup := '3';
        Row."Customer No." := '';
        Row.Debtor := '1';
        Row.Insert();
        Row.SetRange(CustomerGroup, '2');
    end;

    // The view of the records before the one under test.
    procedure Before(View: Text)
    begin
        ViewBefore := View;
    end;

    // The one expected result of `View` on the four receivers.
    procedure CheckDigits(View: Text; Expected: Text)
    var
        Row: Record "SVM Digits Row";
        TempRow: Record "SVM Digits Row" temporary;
        Ref: RecordRef;
    begin
        SeedDigits(Row);
        SeedDigits(TempRow);
        Commit();
        asserterror SetDigitsView(Row, View);
        Check('Record', View, Raised(View) + ShownDigits(Row), Expected);
        Ref.GetTable(Row);
        Ref.SetView(ViewBefore);
        asserterror SetRefView(Ref, View);
        Check('RecordRef', View, Raised(View) + ShownDigitsRef(Ref), Expected);
        asserterror SetDigitsView(TempRow, View);
        Check('temporary Record', View, Raised(View) + ShownDigits(TempRow), Expected);
        Clear(Ref);
        Ref.GetTable(TempRow);
        Ref.SetView(ViewBefore);
        asserterror SetRefView(Ref, View);
        Check('temporary RecordRef', View, Raised(View) + ShownDigitsRef(Ref), Expected);
    end;


    local procedure SetDigitsView(var Row: Record "SVM Digits Row"; View: Text)
    begin
        Row.SetView(View);
        Error('no error');
    end;

    local procedure ShownDigits(var Row: Record "SVM Digits Row") Result: Text
    begin
        Result := Row.GetView() + ' | ' + Row.GetFilters() + ' | ';
        if Row.FindSet() then
            repeat
                Result += Row."Code";
            until Row.Next() = 0;
    end;

    local procedure SeedDigits(var Row: Record "SVM Digits Row")
    begin
        Row.Reset();
        Row.DeleteAll();
        AddDigits(Row, 'A', 'C1', 'X', 1, 'S', 'P', 'V', 'Q');
        AddDigits(Row, 'B', 'C2', 'C1', 2, 'N', 'N', 'U', 'V');
        AddDigits(Row, 'C', 'C1', 'W', 1, 'S', 'O', 'Q', 'U');
        AddDigits(Row, 'D', 'C3', 'C2', 1, 'N', 'S', 'W', 'R');
        AddDigits(Row, 'E', 'C2', 'X', 2, 'N', 'P', 'V', 'V');
        AddDigits(Row, 'F', 'C1', 'W', 2, 'S', 'N', 'U', 'Q');
        Row.SetView(ViewBefore);
    end;

    local procedure AddDigits(var Row: Record "SVM Digits Row"; NewCode: Code[20]; CustomerNo: Code[20]; Field2: Code[20]; Amount: Integer; Region: Code[10]; Five: Code[20]; Eight: Code[20]; Name: Code[20])
    begin
        Row.Init();
        Row."Code" := NewCode;
        Row."Customer No." := CustomerNo;
        Row.Field2 := Field2;
        Row.Amount := Amount;
        Row.Region := Region;
        Row."5" := Five;
        Row."Field 8" := Eight;
        Row.Name := Name;
        Row.Field99 := Name;
        Row."77" := Eight;
        Row.Insert();
    end;

    local procedure ShownDigitsRef(var Ref: RecordRef) Result: Text
    begin
        Result := Ref.GetView() + ' | ' + Ref.GetFilters() + ' | ';
        if Ref.FindSet() then
            repeat
                Result += Format(Ref.FieldIndex(1).Value());
            until Ref.Next() = 0;
    end;
}

codeunit 50200 "SVM Start_NamesTheFirstField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Customer=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(1)) | CustomerGroup: 1 | 11');
    end;
}

codeunit 50201 "SVM Start_FirstFieldInAPair"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Cust=FILTER(1),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(1),Town=FILTER(8)) | CustomerGroup: 1, Town: 8 | 11');
    end;
}

codeunit 50202 "SVM Start_InSorting"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('SORTING(Customer N)', 'VERSION(1) SORTING(Customer No.) |  | 31');
    end;
}

codeunit 50203 "SVM Start_DeclarationOrder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Abc=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Abc One=FILTER(1)) | Abc One: 1 | 0');
    end;
}

codeunit 50204 "SVM Start_InTheExtension"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Abf=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Abf Ext=FILTER(1)) | Abf Ext: 1 | 0');
    end;
}

codeunit 50205 "SVM Start_NameBeforeCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(To=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town Code=FILTER(1)) | Town Code: 1 | 0');
    end;
}

codeunit 50206 "SVM Caption_BeforeStartOfName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Town=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(1)) | Town: 1 | 0');
    end;
}

codeunit 50207 "SVM Start_OfCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Customer R=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Customer Ref=FILTER(1)) | Customer Ref: 1 | 13');
    end;
}

codeunit 50208 "SVM SystemField_Start"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Created=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(Created At=FILTER(==)) | Created At: == | 31');
    end;
}

codeunit 50209 "SVM Caption_GermanInEnglish"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Debitor=FILTER(1),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50210 "SVM Caption_German"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('WHERE(Debitor=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Customer Ref=FILTER(1)) | Customer Ref: 1 | 13');
    end;
}

codeunit 50211 "SVM Caption_GermanStart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('SORTING(Za)', 'VERSION(1) SORTING(Number) |  | 31');
    end;
}

codeunit 50212 "SVM Caption_EnglishInGerman"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('WHERE(Customer Ref=FILTER(1),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50213 "SVM TranslationFile_German"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('WHERE(Lieferant=FILTER(1),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8),Supplier=FILTER(1)) | Town: 8, Supplier: 1 | 0');
    end;
}

codeunit 50214 "SVM TranslationFile_English"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(Lieferant=FILTER(1),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50215 "SVM Caption_GermanSystemField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('WHERE(Erstellt v=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(Created By=FILTER(==)) | Created By: == | 31');
    end;
}

codeunit 50216 "SVM Malformed_German"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1031);
        H.CheckNames('WHERE(Zip)', 'DB:Ok: Ungültiger Ausdruck folgenden Typs: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50217 "SVM NoOperator_UnitCostLCY"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Unit Cost (LCY))', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50218 "SVM NoOperator_Status"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Status)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50219 "SVM NoOperator_Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Open)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50220 "SVM NoOperator_ExtValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Ext Value)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50221 "SVM NoOperator_Name"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50222 "SVM NoKeyword_UnitCostLCY"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Unit Cost (LCY)=0)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50223 "SVM NoKeyword_Status"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Status=Open)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50224 "SVM NoKeyword_Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Status=Open)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50225 "SVM NoKeyword_ExtValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Ext Value=C1)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50226 "SVM NoKeyword_Name"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=X)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50227 "SVM EmptyFilter_UnitCostLCY"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Unit Cost (LCY)=FILTER())', 'VERSION(1) SORTING(Code) WHERE(Unit Cost (LCY)=FILTER(==)) | Unit Cost (LCY): == | 4A');
    end;
}

codeunit 50228 "SVM EmptyFilter_Status"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Status=FILTER())', 'VERSION(1) SORTING(Code) WHERE(Status=FILTER(==)) | Status: == | 4A');
    end;
}

codeunit 50229 "SVM EmptyFilter_Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Open=FILTER())', 'VERSION(1) SORTING(Code) WHERE(Open=FILTER(==)) | Open: == | 4A');
    end;
}

codeunit 50230 "SVM EmptyFilter_ExtValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Ext Value=FILTER())', 'VERSION(1) SORTING(Code) WHERE(Ext Value=FILTER(==)) | Ext Value: == | 4A');
    end;
}

codeunit 50231 "SVM EmptyFilter_Name"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=FILTER())', 'VERSION(1) SORTING(Code) WHERE(Name=FILTER(==)) | Name: == | 4A');
    end;
}

codeunit 50232 "SVM UnknownBeside_UnitCostLCY"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Unit Cost (LCY)=FILTER(0))', 'VERSION(1) SORTING(Code) WHERE(Unit Cost (LCY)=FILTER(0)) | Unit Cost (LCY): 0 | 4A');
    end;
}

codeunit 50233 "SVM UnknownBeside_Status"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Status=FILTER(Open))', 'VERSION(1) SORTING(Code) WHERE(Status=FILTER(Open)) | Status: Open | 4A');
    end;
}

codeunit 50234 "SVM UnknownBeside_Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Status=FILTER(Open))', 'VERSION(1) SORTING(Code) WHERE(Status=FILTER(Open)) | Status: Open | 4A');
    end;
}

codeunit 50235 "SVM UnknownBeside_ExtValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Ext Value=FILTER(C1))', 'VERSION(1) SORTING(Code) WHERE(Ext Value=FILTER(C1)) | Ext Value: C1 | 3A');
    end;
}

codeunit 50236 "SVM UnknownBeside_Name"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Name=FILTER(X))', 'VERSION(1) SORTING(Code) WHERE(Name=FILTER(X)) | Name: X | 0');
    end;
}

codeunit 50237 "SVM List_Five"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Customer No.=FILTER(C1),Code=FILTER(A|B|C),Amount=FILTER(>0),Region=FILTER(N),Unit Cost (LCY)=FILTER(0))', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),Amount=FILTER(>0),Area=FILTER(N),Unit Cost (LCY)=FILTER(0)) | Code: A|B|C, Customer No.: C1, Amount: >0, Area: N, Unit Cost (LCY): 0 | 1A');
    end;
}

codeunit 50238 "SVM List_TenConstEnds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Customer No.=CONST(C1),Code=FILTER(A|B|C),Amount=FILTER(>0),Region=FILTER(N),Unit Cost (LCY)=FILTER(0),Status=CONST(Open),Open=CONST(No),Posted On=FILTER(),$systemId=FILTER(),Name=CONST(X))', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),Amount=FILTER(>0),Area=FILTER(N),Unit Cost (LCY)=FILTER(0),Status=FILTER(Open),Posted On=FILTER(==),Open=FILTER(false),Name=FILTER(X),System ID=FILTER(==)) | Code: A|B|C, Customer No.: C1, Amount: >0, Area: N, Unit Cost (LCY): 0, Status: Open, Posted On: ==, Open: No, Name: X, System ID: == | 0');
    end;
}

codeunit 50239 "SVM List_TenUnknown"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Customer No.=FILTER(C1),Code=FILTER(A|B|C),Amount=FILTER(>0),Region=FILTER(N),NoSuch=FILTER(X),(NoSuch=FILTER(X),NoSuch)x=FILTER(X),Posted On=FILTER(),$systemId=FILTER(),Name=FILTER(<>X))', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),Amount=FILTER(>0),Area=FILTER(N),Posted On=FILTER(==),Name=FILTER(<>X),System ID=FILTER(==)) | Code: A|B|C, Customer No.: C1, Amount: >0, Area: N, Posted On: ==, Name: <>X, System ID: == | 1A');
    end;
}

codeunit 50240 "SVM List_FiveBadLast"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Customer No.=FILTER(C1),Code=FILTER(A|B|C),Amount=FILTER(>0),Region=FILTER(N),Region=N)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50241 "SVM List_FiveBadFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(=FILTER(X),Code=FILTER(A|B|C),Amount=FILTER(>0),Region=FILTER(N),Unit Cost (LCY)=FILTER(0))', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50242 "SVM Part_Twice"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('SORTING(Region) SORTING(Code)', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50243 "SVM Part_OrderEmpty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('ORDER()', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50244 "SVM Sorting_UnknownFirst"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('SORTING(NoSuch,Region)', 'VERSION(1) SORTING(Area) |  | 4A');
    end;
}

codeunit 50245 "SVM Const_FilterSigns"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=CONST(1|2))', 'VERSION(1) SORTING(Code) WHERE(Name=FILTER(''1|2'')) | Name: ''1|2'' | 0');
    end;
}

codeunit 50246 "SVM Const_FirstParenthesis"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=CONST(a(b),Region=FILTER(N))', 'VERSION(1) SORTING(Code) WHERE(Area=FILTER(N),Name=FILTER(''a(b'')) | Area: N, Name: ''a(b'' | 0');
    end;
}

codeunit 50247 "SVM Filter_QuotedParenthesis"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=FILTER(''a)b''))', 'VERSION(1) SORTING(Code) WHERE(Name=FILTER(''a)b'')) | Name: ''a)b'' | 0');
    end;
}

codeunit 50248 "SVM Twice_LastCounts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Code=FILTER(),Code=FILTER(A))', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A)) | Code: A | 1A');
    end;
}

codeunit 50249 "SVM Refused_Timestamp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(T=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(timestamp=FILTER(1)) | timestamp: 1 | 0');
    end;
}

codeunit 50250 "SVM Refused_ConstWildcard"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Name=CONST(X*))', 'VERSION(1) SORTING(Code) WHERE(Name=FILTER(=''X*'')) | Name: =''X*'' | 0');
    end;
}

codeunit 50251 "SVM Refused_SystemId"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(SystemId=FILTER())', 'VERSION(1) SORTING(Code) |  | 4A');
    end;
}

codeunit 50252 "SVM French_Caption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('WHERE(Acheteur=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Buyer Ref=FILTER(1)) | Buyer Ref: 1 | 0');
    end;
}

codeunit 50253 "SVM French_StartOfCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('SORTING(Ach)', 'VERSION(1) SORTING(Buyer Ref) |  | 31');
    end;
}

codeunit 50254 "SVM French_EnglishCaptionOnly"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('WHERE(Customer Ref=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Customer Ref=FILTER(1)) | Customer Ref: 1 | 13');
    end;
}

codeunit 50255 "SVM French_EnglishBesideFrench"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('WHERE(Buyer Ref=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) |  | 31');
    end;
}

codeunit 50256 "SVM French_SystemField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('WHERE(Créé p=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(Created By=FILTER(==)) | Created By: == | 31');
    end;
}

codeunit 50257 "SVM French_Raises"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1036);
        H.CheckNames('WHERE(NoSuch=FILTER(X),=FILTER())', 'DB:Ok: Expression non valide du type : table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50258 "SVM Danish_Caption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1030);
        H.CheckNames('WHERE(Indkøber=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Buyer Ref=FILTER(1)) | Buyer Ref: 1 | 0');
    end;
}

codeunit 50259 "SVM Danish_SystemField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1030);
        H.CheckNames('WHERE(Redigeret af=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(Modified By=FILTER(==)) | Modified By: == | 31');
    end;
}

codeunit 50260 "SVM Danish_Raises"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1030);
        H.CheckNames('WHERE(Zip)', 'DB:Ok: Ugyldigt udtryk af typen: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50261 "SVM Spanish_UnknownName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1034);
        H.CheckNames('WHERE(NoSuch=FILTER(X),Zip=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50262 "SVM Spanish_SystemField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1034);
        H.CheckNames('WHERE(Autor=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(Created By=FILTER(==)) | Created By: == | 31');
    end;
}

codeunit 50263 "SVM Spanish_Raises"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1034);
        H.CheckNames('WHERE()', 'DB:Ok: Expresión de tipo no válida: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50264 "SVM Dutch_Caption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1043);
        H.CheckNames('WHERE(Town=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50265 "SVM Dutch_Raises"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1043);
        H.CheckNames('WHERE()', 'DB:Ok: Ongeldige expressie met type: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50266 "SVM BelgianDutch_SystemField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(2067);
        H.CheckNames('WHERE(Systeem-id=FILTER())', 'VERSION(1) SORTING(CustomerGroup) WHERE(System ID=FILTER(==)) | System ID: == | 31');
    end;
}

codeunit 50267 "SVM BelgianDutch_Raises"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(2067);
        H.CheckNames('WHERE()', 'DB:Ok: Ongeldige expressie met type: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50268 "SVM SyntaxErrorBehindTimestamp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(timestamp=FILTER(1),=FILTER())', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(CustomerGroup) WHERE(CustomerGroup=FILTER(2)) | CustomerGroup: 2 | 12');
    end;
}

codeunit 50269 "SVM SortingBehindWhere"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Field99=FILTER(X),Code=FILTER(A)) SORTING(Code)', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A)) | Code: A | 1A');
    end;
}

codeunit 50270 "SVM VersionBehindWhere"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(NoSuch=FILTER(X),Code=FILTER(A)) VERSION(1)', 'VERSION(1) SORTING(Code) WHERE(Code=FILTER(A)) | Code: A | 1A');
    end;
}

codeunit 50271 "SVM SameFieldTwice_Temporary"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Customer No.=FILTER(C1),Customer No.=FILTER(C2),Field99=FILTER(X))', 'VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50272 "SVM TwoDirections"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('SORTING(Code) ORDER(Ascending,Descending) WHERE(NoSuch=FILTER(X),Code=FILTER(A))', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50273 "SVM OptionMemberWithSign"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckNames('WHERE(State=CONST(Paid?))', 'VERSION(1) SORTING(CustomerGroup) WHERE(State=FILTER(Paid?)) | State: Paid? | 0');
    end;
}

codeunit 50274 "SVM OptionQuoted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Status=CONST(''Open''))', 'InvalidOptionString: ''''Open'''' is not an option. The existing options are: Open,Released | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50275 "SVM IntegerQuoted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Amount=CONST(''5''))', 'Evaluate: The value "''5''" can''t be evaluated into type Integer. | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50276 "SVM Swedish_Caption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1053);
        H.CheckNames('WHERE(Town=FILTER(8))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Town=FILTER(8)) | Town: 8 | 31');
    end;
}

codeunit 50277 "SVM Swedish_UnknownName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1053);
        H.CheckNames('WHERE(Lieferant=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) |  | 31');
    end;
}

codeunit 50278 "SVM Swedish_StartOfName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1053);
        H.CheckNames('WHERE(Customer N=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Customer No.=FILTER(1)) | Customer No.: 1 | 12');
    end;
}

codeunit 50279 "SVM Swedish_StartOfCaption"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(1053);
        H.CheckNames('WHERE(Customer Re=FILTER(1))', 'VERSION(1) SORTING(CustomerGroup) WHERE(Customer Ref=FILTER(1)) | Customer Ref: 1 | 13');
    end;
}

codeunit 50280 "SVM Refused_EqualsAlone"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('WHERE(Code=FILTER(=))', 'InvalidFilterExpression: A value is expected after the ''=''. | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50281 "SVM Refused_SortingFlowFilter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckKinds('SORTING(Row Filter)', 'DB:Ok: Sorting cannot be done based on the Row Filter field(s) in the SVM Kinds Row table. | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50282 "SVM Digits_BesideField2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('WHERE(Customer No.=FILTER(C1),NoSuch=FILTER(X))', 'VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1)) | Customer No.: C1 | ACF');
    end;
}

codeunit 50283 "SVM Digits_SortingBesideField2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Customer No.,NoSuch)', 'VERSION(1) SORTING(Customer No.,Area) |  | ACFBED');
    end;
}

codeunit 50284 "SVM Digits_Field2IsTheNumber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('WHERE(Field2=FILTER(C1))', 'VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1)) | Customer No.: C1 | ACF');
    end;
}

codeunit 50285 "SVM Digits_Field99NamesNothing"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('WHERE(Field99=FILTER(Q))', 'VERSION(1) SORTING(Code) |  | ABCDEF');
    end;
}

codeunit 50286 "SVM Digits_QuotedNumber"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('WHERE("5"=FILTER(P))', 'VERSION(1) SORTING(Code) WHERE(Area=FILTER(P)) | Area: P | ');
    end;
}

codeunit 50287 "SVM Order_DroppedOfTwo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Code,NoSuch) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) WHERE(Amount=FILTER(2)) | Amount: 2 | BEF');
    end;
}

codeunit 50288 "SVM Order_DroppedOfThree"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Region,NoSuch,Code) ORDER(Ascending,Descending)', 'VERSION(1) SORTING(Area,Code) ORDER(Ascending,Descending) |  | EDBFCA');
    end;
}

codeunit 50289 "SVM Order_DroppedOfThree_Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Region,NoSuch,Code) ORDER(Ascending,Descending,Ascending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Area,Code) WHERE(Amount=FILTER(2)) | Amount: 2 | BEF');
    end;
}

codeunit 50290 "SVM Order_AllDropped"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(NoSuch,NoSuch2) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) WHERE(Amount=FILTER(2)) | Amount: 2 | BEF');
    end;
}

codeunit 50291 "SVM Order_StartOfAKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Amount) ORDER(Ascending,Descending,Ascending)', 'VERSION(1) SORTING(Amount,Area,Customer No.) ORDER(Ascending,Descending,Ascending) |  | ACDFBE');
    end;
}

codeunit 50292 "SVM Order_StartOfAKey_TooFew"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Amount,Region) ORDER(Descending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Amount,Area,Customer No.) WHERE(Amount=FILTER(2)) | Amount: 2 | BEF');
    end;
}

codeunit 50293 "SVM Order_WrongCountKeeps"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WellFormed_StartOfAKey()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.Before('SORTING(Region,Code) ORDER(Descending) WHERE(Amount=FILTER(2))');
        H.CheckDigits('WHERE(Region=FILTER(S)) SORTING(Amount) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Amount,Area,Customer No.) ORDER(Descending) WHERE(Amount=FILTER(2)) | Amount: 2 | FEB');
    end;

    [Test]
    procedure WellFormed_PrimaryKey()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.Before('SORTING(Region,Code) ORDER(Descending) WHERE(Amount=FILTER(2))');
        H.CheckDigits('SORTING(Code) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) ORDER(Descending) WHERE(Amount=FILTER(2)) | Amount: 2 | FEB');
    end;

    [Test]
    procedure WellFormed_NoSorting()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.Before('SORTING(Region,Code) ORDER(Descending) WHERE(Amount=FILTER(2))');
        H.CheckDigits('ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) ORDER(Descending) WHERE(Amount=FILTER(2)) | Amount: 2 | FEB');
    end;

    [Test]
    procedure WellFormed_WithoutAKey()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.Before('SORTING(Region,Code) ORDER(Descending) WHERE(Amount=FILTER(2))');
        H.CheckDigits('SORTING(Name) ORDER(Ascending,Descending) WHERE(Region=FILTER(S))', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Name) ORDER(Descending) WHERE(Amount=FILTER(2)) | Amount: 2 | EBF');
    end;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.Before('SORTING(Region,Code) ORDER(Descending) WHERE(Amount=FILTER(2))');
        H.CheckDigits('SORTING(Amount,NoSuch) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Amount,Area,Customer No.) ORDER(Descending) WHERE(Amount=FILTER(2)) | Amount: 2 | FEB');
    end;
}

codeunit 50294 "SVM Order_TiesBehindTheKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Amount) ORDER(Descending,Descending,Descending)', 'VERSION(1) SORTING(Amount,Area,Customer No.) ORDER(Descending) |  | FBEACD');
    end;
}

codeunit 50295 "SVM Order_TiesAndDropped"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Amount,NoSuch,Region) ORDER(Descending,Descending,Descending)', 'VERSION(1) SORTING(Amount,Area,Customer No.) ORDER(Descending) |  | FBEACD');
    end;
}

codeunit 50296 "SVM Order_WithoutAKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Name,Amount) ORDER(Ascending,Descending)', 'VERSION(1) SORTING(Name,Amount) ORDER(Ascending,Descending) |  | FADCBE');
    end;
}

codeunit 50297 "SVM Order_WithoutAKey_Dropped"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Name,NoSuch,Amount) ORDER(Descending,Ascending)', 'VERSION(1) SORTING(Name,Amount) ORDER(Descending,Ascending) |  | BECDAF');
    end;
}

codeunit 50298 "SVM Same_ConstThenEmptySorting"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        // As on main, without the mark of the assumption.
        H.Start(0);
        H.CheckKinds('WHERE(Amount=CONST(5)) SORTING()', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;
}

codeunit 50299 "SVM Same_VersionThenEmptySort"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        // As on main, without the mark of the assumption.
        H.Start(0);
        H.CheckKinds('VERSION(2) SORTING()', 'DB:Ok: Invalid expression of type: table view.\<view> | VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2)) | Customer No.: C2 | 1B');
    end;

    [Test]
    procedure WrongDirections_SameKey()
    var
        H: Codeunit "SVM Rule Helper";
    begin
        H.Start(0);
        H.CheckDigits('SORTING(Code) ORDER(Ascending,Descending)', 'DB:Ok: The number of ascending/descending specifications in the ORDER clause must either be 1 or the same as number of fields specified in the SORTING clause. | VERSION(1) SORTING(Code) WHERE(Amount=FILTER(2)) | Amount: 2 | BEF');
    end;

    [Test]
    procedure WrongDirections_KeyNotRead()
    var
        R: Record "SVM Digits Row";
    begin
        // The key changes, but nothing reads it: as on main.
        asserterror R.SetView('SORTING(Amount) ORDER(Ascending,Descending)');
        if GetLastErrorCode() <> 'DB:Ok' then
            Error('code %1', GetLastErrorCode());
        R.SetRange(Amount, 2);
        if R.GetFilter(Amount) <> '2' then
            Error('filter %1', R.GetFilter(Amount));
        R.SetCurrentKey(Code);
        if R.GetView() <> 'VERSION(1) SORTING(Code) WHERE(Amount=FILTER(2))' then
            Error('view %1', R.GetView());
    end;
}
