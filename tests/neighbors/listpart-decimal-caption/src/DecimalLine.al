using System.Reflection;

// local object: the Document key supplies the link while the first line is entered.
table 69983 "REC Caption Header"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Active; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: two Decimal fields carry different literal classes resolved by CCA Own Log.
table 69984 "REC Caption Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Parent; Code[20]) { }
        field(5; Token; Code[20]) { }
        field(2; Id; Integer) { }
        field(3; Amount; Decimal) { CaptionClass = 'CCAOCDoc,Amount'; }
        field(4; Price; Decimal) { CaptionClass = 'CCAOCDoc,Price'; }
    }
    keys { key(PK; Parent, Id) { Clustered = true; } }
}

// local object: the second write follows New on a delayed-insert ListPart.
page 69984 "REC Caption Lines"
{
    PageType = ListPart;
    SourceTable = "REC Caption Line";
    DelayedInsert = true;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Token; Rec.Token) { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
                field(Price; Rec.Price) { ApplicationArea = All; }
            }
        }
    }
}

// local object: a new Document hosts the linked ListPart during writes.
page 69983 "REC Caption Document"
{
    PageType = Document;
    PopulateAllFields = true;
    SourceTableView = where(Active = const(true));
    SourceTable = "REC Caption Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "REC Caption Lines")
            {
                ApplicationArea = All;
                SubPageLink = Parent = field(Id);
            }
        }
    }
}

page 69985 "REC Caption Card"
{
    PageType = Card;
    PopulateAllFields = true;
    SourceTable = "REC Caption Header";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "REC Caption Lines")
            {
                ApplicationArea = All;
                SubPageLink = Parent = field(Id);
            }
        }
    }
}

codeunit 62400 "CCA Own Log"
{
    SingleInstance = true;

    var
        Calls: Text;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Calls;
        Calls := '';
        if Result = '' then
            exit('none');
        exit(Result);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    var
        AreaKey: Text;
        LanguageText: Text;
    begin
        AreaKey := CaptionArea.Trim().ToUpper();
        if not (AreaKey.StartsWith('CCAO') or CaptionExpr.Contains('ccao')) then
            exit;
        if Language = GlobalLanguage() then
            LanguageText := 's'
        else
            LanguageText := Format(Language);
        Calls += '(' + CaptionArea + '|' + CaptionExpr + '|' + LanguageText + ')';
        if AreaKey.StartsWith('CCAOC') then begin
            Caption := 'R[' + CaptionExpr + ']';
            Resolved := true;
        end;

    end;
}

codeunit 51883 "REC LiteralFieldCapti Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ListPart_SetValue_SecondDecimalRow_NoRepeatResolution()
    var
        Doc: TestPage "REC Caption Document";
        Log: Codeunit "CCA Own Log";
        Line: Record "REC Caption Line";
        AfterHeader: Text;
        AtFirst: Text;
        AtSecond: Text;
        Value: Decimal;
    begin
        Initialize();
        Log.Take();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        AfterHeader := Log.Take();
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Lines.Price.SetValue(Value);
        AtFirst := Log.Take();
        Doc.Lines.New();
        Value := 20;
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Lines.Price.SetValue(Value);
        AtSecond := Log.Take();
        Doc.Lines.New();
        Doc.Close();

        if (AfterHeader <> '(CCAOCDoc|Amount|s)(CCAOCDoc|Price|s)') or (AtFirst <> 'none') or (AtSecond <> 'none') then
            Error('Resolver after header entry [%1], first line [%2], second line [%3].', AfterHeader, AtFirst, AtSecond);
        Line.SetRange(Parent, 'D01');
        if Line.Count() <> 2 then
            Error('Expected two lines, got %1.', Line.Count());
        Line.FindFirst();
        if (Line.Amount <> 10) or (Line.Price <> 10) then
            Error('First line amounts were %1 and %2.', Line.Amount, Line.Price);
        Line.FindLast();
        if (Line.Amount <> 20) or (Line.Price <> 20) then
            Error('Second line amounts were %1 and %2.', Line.Amount, Line.Price);
    end;

    [Test]
    procedure CardHost()
    var
        Doc: TestPage "REC Caption Card";
        Value: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure TextInput()
    var
        Doc: TestPage "REC Caption Document";
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Amount.SetValue('10');
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Amount.SetValue('10');
        Doc.Close();
    end;

    [Test]
    procedure ExplicitRead()
    var
        Doc: TestPage "REC Caption Document";
        CaptionText: Text;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Doc.Lines.Token.SetValue('ONE');
        CaptionText := Doc.Lines.Amount.Caption();
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        CaptionText := Doc.Lines.Amount.Caption();
        Doc.Close();
    end;

    [Test]
    procedure WriteFromHelper()
    begin
        WriteTwoLines();
    end;

    local procedure WriteTwoLines()
    var
        Doc: TestPage "REC Caption Document";
        Value: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Value := 10;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Close();
    end;

    [Test]
    procedure VariantInput()
    var
        Doc: TestPage "REC Caption Document";
        Value: Variant;
        Amount: Decimal;
    begin
        Initialize();
        Doc.OpenNew();
        Doc.Id.SetValue('D01');
        Amount := 10;
        Value := Amount;
        Doc.Lines.Token.SetValue('ONE');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Lines.New();
        Doc.Lines.Token.SetValue('TWO');
        Doc.Lines.Amount.SetValue(Value);
        Doc.Close();
    end;

    local procedure Initialize()
    var
        Header: Record "REC Caption Header";
        Line: Record "REC Caption Line";
    begin
        Line.DeleteAll();
        Header.DeleteAll();
    end;
}
