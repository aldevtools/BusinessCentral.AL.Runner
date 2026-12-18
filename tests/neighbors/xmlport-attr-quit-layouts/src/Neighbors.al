// Neighbors of the Quit of a text attribute's OnAfterAssignVariable in a linked child row (corpus XpAutoUpdateAssign.al:2386
// FreshChild_LangTagQuit, assumption xmlport-stored-again-assign-triggers `skipped_again::attr_flow_measured`): the layouts the
// gate does not read (a row right below the root, AutoUpdate, a second attribute, a field element) keep main's path.
table 97920 "NB AQ Hdr"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 97921 "NB AQ Lang"
{
    fields { field(1; HdrCode; Code[10]) { } field(2; Tag; Text[10]) { } field(3; Note; Text[20]) { } }
    keys { key(PK; HdrCode, Tag) { Clustered = true; } }
}

xmlport 97930 "NB AQ Measured"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    MinOccurs = Zero;
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

xmlport 97931 "NB AQ Root Level"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Lang; "NB AQ Lang")
            {
                MinOccurs = Zero;
                textattribute(LangTag)
                {
                    XmlName = 'Tag';

                    trigger OnAfterAssignVariable()
                    begin
                        Lang.Tag := LangTag;
                        currXMLport.Quit();
                    end;
                }
            }

        }
    }
}

xmlport 97932 "NB AQ Auto Update"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    MinOccurs = Zero;
                    AutoUpdate = true;
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

xmlport 97933 "NB AQ Two Attrs"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    MinOccurs = Zero;
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                    fieldattribute(Note; Lang.Note) { }
                }
            }

        }
    }
}

xmlport 97934 "NB AQ With Element"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    MinOccurs = Zero;
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                    fieldelement(NoteEl; Lang.Note) { XmlName = 'Note'; }
                }
            }

        }
    }
}

xmlport 97935 "NB AQ Parent AutoUpdate"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                AutoUpdate = true;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

xmlport 97936 "NB AQ Parent AutoReplace"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                AutoReplace = true;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

xmlport 97937 "NB AQ Parent Temporary"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                UseTemporary = true;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

xmlport 97938 "NB AQ Parent NoAutoSave"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Hdr; "NB AQ Hdr")
            {
                MinOccurs = Zero;
                AutoSave = false;
                fieldattribute(Code; Hdr.Code) { }
                tableelement(Lang; "NB AQ Lang")
                {
                    LinkTable = Hdr;
                    LinkFields = HdrCode = field(Code);
                    textattribute(LangTag)
                    {
                        XmlName = 'Tag';

                        trigger OnAfterAssignVariable()
                        begin
                            Lang.Tag := LangTag;
                            currXMLport.Quit();
                        end;
                    }
                }
            }

        }
    }
}

codeunit 97940 "NB AQ Tests"
{
    Subtype = Test;

    local procedure Run(XmlPortId: Integer; Xml: Text): Integer
    var
        B: Record "NB AQ Blob";
        O: OutStream;
        I: InStream;
        L: Record "NB AQ Lang";
        H: Record "NB AQ Hdr";
    begin
        L.DeleteAll();
        H.DeleteAll();
        B.Data.CreateOutStream(O);
        O.WriteText(Xml);
        B.Data.CreateInStream(I);
        Xmlport.Import(XmlPortId, I);
        exit(L.Count());
    end;

    local procedure Expect(Rows: Integer)
    begin
        if Rows <> 0 then
            Error('the row was stored (%1 rows): the Quit did not end the import before it', Rows);
    end;

    [Test]
    procedure Measured_LinkedChildAttribute()
    begin
        Expect(Run(97930, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;

    [Test]
    procedure RowRightBelowTheRoot()
    begin
        Expect(Run(97931, '<Root><Lang Tag="en"/></Root>'));
    end;

    [Test]
    procedure AutoUpdateRow()
    begin
        Expect(Run(97932, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;

    [Test]
    procedure TwoAttributes()
    begin
        Expect(Run(97933, '<Root><Hdr Code="H1"><Lang Tag="en" Note="n"/></Hdr></Root>'));
    end;

    [Test]
    procedure AttributeAndElement()
    begin
        Expect(Run(97934, '<Root><Hdr Code="H1"><Lang Tag="en"><Note>n</Note></Lang></Hdr></Root>'));
    end;

    [Test]
    procedure ParentAutoUpdate()
    begin
        Expect(Run(97935, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;

    [Test]
    procedure ParentAutoReplace()
    begin
        Expect(Run(97936, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;

    [Test]
    procedure ParentTemporary()
    begin
        Expect(Run(97937, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;

    [Test]
    procedure ParentNoAutoSave()
    begin
        Expect(Run(97938, '<Root><Hdr Code="H1"><Lang Tag="en"/></Hdr></Root>'));
    end;
}

table 97922 "NB AQ Blob"
{
    fields { field(1; "No."; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
