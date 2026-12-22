// The suite of the pin with child rows that have no trigger but OnAfterInitRecord, and their neighbors (review round 1
// of the runner pull request for issue 6924). Each Line takes its LineNo from the document.

// Language, Line and Evaluator rows with no trigger but OnAfterInitRecord.
xmlport 50130 "NB SKS Quiet"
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
                tableelement(SuiteLang; "NB SKS Lang")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Language';

                    fieldattribute(Tag; SuiteLang.Tag) { Occurrence = Required; }

                    trigger OnAfterInitRecord()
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

                    fieldattribute(LineNo; Line.LineNo) { Occurrence = Required; }
                    fieldattribute(Cu; Line.Cu) { Occurrence = Required; }
                    tableelement(LineEval; "NB SKS Eval")
                    {
                        LinkTable = Line;
                        LinkFields = SuiteCode = field(SuiteCode), LineNo = field(LineNo);
                        MinOccurs = Zero;
                        XmlName = 'Evaluator';

                        fieldattribute(Name; LineEval.Name) { Occurrence = Required; }

                        trigger OnAfterInitRecord()
                        begin
                            if Skipped.Contains(Suite.Code) then
                                currXMLport.Skip();
                        end;
                    }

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

// The Line row is UseTemporary.
xmlport 50131 "NB SKS TempLeaf"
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
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';
                    UseTemporary = true;

                    fieldattribute(LineNo; Line.LineNo) { Occurrence = Required; }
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

// The Line row has AutoReplace.
xmlport 50132 "NB SKS ReplLeaf"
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
                tableelement(Line; "NB SKS Line")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Line';
                    AutoReplace = true;

                    fieldattribute(LineNo; Line.LineNo) { Occurrence = Required; }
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

// The Line row has triggers of its own (text attribute, field attribute, OnBeforeInsertRecord).
xmlport 50133 "NB SKS ChildTrig"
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
                tableelement(SuiteLang; "NB SKS Lang")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    MinOccurs = Zero;
                    XmlName = 'Language';

                    fieldattribute(Tag; SuiteLang.Tag) { Occurrence = Required; }

                    trigger OnAfterInitRecord()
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

                    textattribute(Note)
                    {
                        Occurrence = Optional;

                        trigger OnAfterAssignVariable()
                        begin
                            case Mode of
                                Mode::Break:
                                    currXMLport.Break();
                                Mode::Quit:
                                    currXMLport.Quit();
                                Mode::Log:
                                    L.Add('note:' + Note);
                            end;
                        end;
                    }
                    fieldattribute(LineNo; Line.LineNo) { Occurrence = Required; }
                    fieldattribute(Cu; Line.Cu)
                    {
                        Occurrence = Required;

                        trigger OnAfterAssignField()
                        begin
                            L.Add('cu:' + Format(Line.Cu));
                        end;
                    }

                    trigger OnAfterInitRecord()
                    begin
                        if Skipped.Contains(Suite.Code) and (Mode <> Mode::LaterBreak) then
                            currXMLport.Skip();
                    end;

                    trigger OnBeforeInsertRecord()
                    begin
                        L.Add('lbi:' + Format(Line.Cu));
                        if Mode = Mode::LaterBreak then
                            currXMLport.Break();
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

    procedure SetMode(NewMode: Option Log,Break,Quit,LaterBreak)
    begin
        Mode := NewMode;
    end;

    var
        Skipped: List of [Code[20]];
        L: Codeunit "NB SKS Log";
        Mode: Option Log,Break,Quit,LaterBreak;
}

// An Evaluator row right below the suite, with a SourceTableView const (the AI Test Toolkit shape).
xmlport 50134 "NB SKS SuiteEval"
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
                tableelement(SuiteEval; "NB SKS Eval")
                {
                    LinkTable = Suite;
                    LinkFields = SuiteCode = field(Code);
                    SourceTableView = where(LineNo = const(0));
                    MinOccurs = Zero;
                    XmlName = 'Evaluator';

                    fieldattribute(Name; SuiteEval.Name) { Occurrence = Required; }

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
