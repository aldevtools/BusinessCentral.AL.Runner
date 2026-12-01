// Neighbors of al-runner issue 6924: an install imports an AI test suite that the same app imported before with the same
// file. The key attribute's trigger asks Skip, OnBeforeInsertRecord asks Skip, and each linked child row is skipped by its
// OnAfterInitRecord (corpus PR 1550, XpAutoUpdateAssign.al Suite_SameAppSameHash_Skips). The configuration variables of
// the suite xmlport flip one fact each.
table 50100 "NB SKS Suite"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Description; Text[50]) { }
        field(3; AppId; Text[30]) { }
        field(4; Hash; Text[30]) { }
        field(5; Validation; Boolean) { }
        field(6; Runner; Integer) { }
        field(7; Dataset; Text[100]) { }
        field(8; Frequency; Integer) { }
        field(9; TestType; Integer) { }
    }

    keys { key(PK; Code) { Clustered = true; } }

    trigger OnInsert()
    begin
        if Runner = 0 then
            Runner := 7;
    end;
}

table 50101 "NB SKS Lang"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; SuiteCode; Code[20]) { }
        field(2; Tag; Text[10]) { }
        field(3; Validation; Boolean) { }
    }

    keys { key(PK; SuiteCode, Tag) { Clustered = true; } }
}

table 50102 "NB SKS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; SuiteCode; Code[20]) { }
        field(2; LineNo; Integer) { }
        field(3; Cu; Integer) { }
        field(4; Description; Text[50]) { }
        field(5; Dataset; Text[100]) { }
    }

    keys { key(PK; SuiteCode, LineNo) { Clustered = true; } }
}

table 50103 "NB SKS Eval"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; SuiteCode; Code[20]) { }
        field(2; LineNo; Integer) { }
        field(3; Name; Text[30]) { }
    }

    keys { key(PK; SuiteCode, LineNo, Name) { Clustered = true; } }
}

table 50104 "NB SKS Src"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50105 "NB SKS Log"
{
    SingleInstance = true;

    var
        Buf: Text;

    procedure Add(Entry: Text)
    begin
        Buf += Entry + ';';
    end;

    procedure SuiteRow(S: Record "NB SKS Suite"): Text
    begin
        exit(S.Code + '/' + S.Description + '/' + S.AppId + '/' + S.Hash + '/' + Format(S.Validation) + '/' + Format(S.Runner));
    end;

    procedure Take(): Text
    var
        T: Text;
    begin
        T := Buf;
        Buf := '';
        exit(T);
    end;
}

xmlport 50110 "NB SKS Suite"
{
    Direction = Import;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Suite; "NB SKS Suite")
            {
                MaxOccurs = Unbounded;
                XmlName = 'Suite';

                fieldattribute(Code; Suite.Code)
                {
                    Occurrence = Required;

                    trigger OnAfterAssignField()
                    var
                        Other: Record "NB SKS Suite";
                    begin
                        L.Add('code:' + L.SuiteRow(Suite));
                        if KeySkipAlways then begin
                            Skipped.Add(Suite.Code);
                            currXMLport.Skip();
                        end;
                        Other.SetRange(Code, Suite.Code);
                        if Other.FindFirst() then
                            if Other.AppId = CallerApp then
                                if Other.Hash = CallerHash then begin
                                    Skipped.Add(Suite.Code);
                                    if KeySkip then
                                        currXMLport.Skip();
                                end else
                                    Other.Delete()
                            else
                                Error('Suite %1 belongs to another app.', Suite.Code);
                        Suite.AppId := CallerApp;
                        Suite.Hash := CallerHash;
                    end;
                }
                fieldattribute(Description; Suite.Description) { Occurrence = Optional; }
                fieldattribute(Dataset; Suite.Dataset) { Occurrence = Optional; }
                fieldattribute(Frequency; Suite.Frequency) { Occurrence = Optional; }
                fieldattribute(TestRunnerId; Suite.Runner) { Occurrence = Optional; }
                fieldattribute(TestType; Suite.TestType) { Occurrence = Optional; }
                textattribute(SuiteValidation)
                {
                    XmlName = 'Validation';
                    Occurrence = Optional;

                    trigger OnAfterAssignVariable()
                    begin
                        Suite.Validation := UpperCase(SuiteValidation) = 'TRUE';
                    end;
                }
                tableelement(SuiteLang; "NB SKS Lang")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Language';

                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';
                        Occurrence = Required;

                        trigger OnAfterAssignVariable()
                        begin
                            SuiteLang.Tag := LangTag;
                        end;
                    }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) and ChildSkip then
                            currXMLport.Skip();
                    end;
                }
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';

                    fieldattribute(Cu; Line.Cu) { Occurrence = Required; }
                    fieldattribute(Description; Line.Description) { Occurrence = Optional; }
                    fieldattribute(Dataset; Line.Dataset) { Occurrence = Optional; }
                    tableelement(LineEval; "NB SKS Eval")
                    {
                        LinkTable = Line;
                        LinkFields = SuiteCode = field(SuiteCode), LineNo = field(LineNo);
                        MinOccurs = Zero;
                        XmlName = 'Evaluator';

                        fieldattribute(Name; LineEval.Name) { Occurrence = Required; }

                        trigger OnAfterInitRecord()
                        begin
                            if Skipped.Contains(Suite.Code) and ChildSkip then
                                currXMLport.Skip();
                        end;

                        trigger OnBeforeInsertRecord()
                        begin
                            LineEval.LineNo := Line.LineNo;
                        end;
                    }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) and ChildSkip then
                            currXMLport.Skip();
                    end;

                    trigger OnBeforeInsertRecord()
                    var
                        Last: Record "NB SKS Line";
                    begin
                        Last.SetRange(SuiteCode, Suite.Code);
                        if Last.FindLast() then;
                        Line.LineNo := Last.LineNo + 10000;
                    end;
                }

                trigger OnBeforeInsertRecord()
                begin
                    L.Add('bi:' + L.SuiteRow(Suite));
                    if Skipped.Contains(Suite.Code) then
                        case BeforeInsert of
                            BeforeInsert::Skip:
                                currXMLport.Skip();
                            BeforeInsert::BreakUnbound:
                                currXMLport.BreakUnbound();
                        end;
                end;

                trigger OnBeforeModifyRecord()
                begin
                    L.Add('bm:' + L.SuiteRow(Suite));
                end;

                trigger OnAfterModifyRecord()
                begin
                    L.Add('am:' + L.SuiteRow(Suite));
                end;
            }
        }
    }

    procedure SetCaller(App: Text[30]; HashValue: Text[30])
    begin
        CallerApp := App;
        CallerHash := HashValue;
        KeySkip := true;
        ChildSkip := true;
        BeforeInsert := BeforeInsert::Skip;
    end;

    procedure SetKeySkip(NewKeySkip: Boolean; NewKeySkipAlways: Boolean)
    begin
        KeySkip := NewKeySkip;
        KeySkipAlways := NewKeySkipAlways;
    end;

    procedure SetChildSkip(NewChildSkip: Boolean)
    begin
        ChildSkip := NewChildSkip;
    end;

    procedure SetBeforeInsert(NewBeforeInsert: Option Skip,BreakUnbound,Nothing)
    begin
        BeforeInsert := NewBeforeInsert;
    end;

    var
        L: Codeunit "NB SKS Log";
        Skipped: List of [Code[20]];
        CallerApp: Text[30];
        CallerHash: Text[30];
        KeySkip: Boolean;
        KeySkipAlways: Boolean;
        ChildSkip: Boolean;
        BeforeInsert: Option Skip,BreakUnbound,Nothing;
}

// The Skip asked by the trigger of a field attribute outside the key (Description), not by the key's.
xmlport 50111 "NB SKS DescSkip"
{
    Direction = Import;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Suite; "NB SKS Suite")
            {
                MaxOccurs = Unbounded;
                XmlName = 'Suite';

                fieldattribute(Code; Suite.Code)
                {
                    Occurrence = Required;

                    trigger OnAfterAssignField()
                    var
                        Other: Record "NB SKS Suite";
                    begin
                        if Other.Get(Suite.Code) then
                            Skipped.Add(Suite.Code);
                        Suite.AppId := 'app1';
                    end;
                }
                fieldattribute(Description; Suite.Description)
                {
                    Occurrence = Optional;

                    trigger OnAfterAssignField()
                    begin
                        if Skipped.Contains(Suite.Code) then
                            currXMLport.Skip();
                    end;
                }
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';

                    fieldattribute(Cu; Line.Cu) { Occurrence = Required; }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) then
                            currXMLport.Skip();
                    end;
                }

                trigger OnBeforeInsertRecord()
                begin
                    if Skipped.Contains(Suite.Code) then
                        currXMLport.Skip();
                end;
            }
        }
    }

    var
        Skipped: List of [Code[20]];
}

// The key as a field element whose trigger asks Skip, not a field attribute.
xmlport 50112 "NB SKS ElemKey"
{
    Direction = Import;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Suite; "NB SKS Suite")
            {
                MaxOccurs = Unbounded;
                XmlName = 'Suite';

                fieldelement(Code; Suite.Code)
                {
                    trigger OnAfterAssignField()
                    var
                        Other: Record "NB SKS Suite";
                    begin
                        if Other.Get(Suite.Code) then begin
                            Skipped.Add(Suite.Code);
                            currXMLport.Skip();
                        end;
                        Suite.AppId := 'app1';
                    end;
                }
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';

                    fieldattribute(Cu; Line.Cu) { Occurrence = Required; }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) then
                            currXMLport.Skip();
                    end;
                }

                trigger OnBeforeInsertRecord()
                begin
                    if Skipped.Contains(Suite.Code) then
                        currXMLport.Skip();
                end;
            }
        }
    }

    var
        Skipped: List of [Code[20]];
}

// The skipped suite with a text element child (outside the measured shape): the Line rows below it keep main's path.
xmlport 50113 "NB SKS TextChild"
{
    Direction = Import;
    Format = Xml;
    Encoding = UTF8;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Suite; "NB SKS Suite")
            {
                MaxOccurs = Unbounded;
                XmlName = 'Suite';

                fieldattribute(Code; Suite.Code)
                {
                    trigger OnAfterAssignField()
                    var
                        Other: Record "NB SKS Suite";
                    begin
                        if Other.Get(Suite.Code) then begin
                            Skipped.Add(Suite.Code);
                            currXMLport.Skip();
                        end;
                        Suite.AppId := 'app1';
                    end;
                }
                fieldattribute(Description; Suite.Description) { Occurrence = Optional; }
                textelement(Note) { MinOccurs = Zero; }
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';

                    fieldattribute(Cu; Line.Cu) { Occurrence = Required; }
                    fieldattribute(Description; Line.Description) { Occurrence = Optional; }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) then
                            currXMLport.Skip();
                    end;

                    trigger OnBeforeInsertRecord()
                    var
                        Last: Record "NB SKS Line";
                    begin
                        Last.SetRange(SuiteCode, Suite.Code);
                        if Last.FindLast() then;
                        Line.LineNo := Last.LineNo + 10000;
                    end;
                }

                trigger OnBeforeInsertRecord()
                begin
                    if Skipped.Contains(Suite.Code) then
                        currXMLport.Skip();
                end;
            }
        }
    }

    var
        Skipped: List of [Code[20]];
}
