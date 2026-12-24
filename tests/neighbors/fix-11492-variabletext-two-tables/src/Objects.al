table 78920 "PR Head"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78921 "PR Line"
{
    fields { field(1; Id; Integer) { } field(2; ParentId; Integer) { } field(3; Note; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

xmlport 78920 "PR OneOnceText"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;
                textelement(HKey)
                {
                    trigger OnBeforePassVariable()
                    begin
                        HKey := 'h' + Format(H.Id);
                    end;
                }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78921 "PR LinkedOnceField"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;
                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);


                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78922 "PR UnlinkedOnceField"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;
                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
            tableelement(C; "PR Line")
            {



                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78923 "PR LineOnceField"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {

                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MaxOccurs = Once;

                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78924 "PR BothOnceField"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;
                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MaxOccurs = Once;

                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78925 "PR NestedHeadOnce"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;
                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);

                MinOccurs = Zero;
                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
                        }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78926 "PR NestedLineOnce"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {

                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MaxOccurs = Once;
                MinOccurs = Zero;
                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
                        }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78927 "PR SkipFirst"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;

                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                    if H.Id = 1 then
                        currXMLport.Skip();
                end;
            }
            tableelement(C; "PR Line")
            {

                LinkTable = H;
                LinkFields = ParentId = field(Id);
                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ':' + Format(C.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78928 "PR BreakFirst"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;

                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                    currXMLport.Break();
                end;
            }
            tableelement(C; "PR Line")
            {

                LinkTable = H;
                LinkFields = ParentId = field(Id);
                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ':' + Format(C.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78929 "PR FixedOne"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;
    TextEncoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;

                fieldelement(Id; H.Id) { Width = 3; }
                fieldelement(Name; H.Name) { Width = 5; }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78930 "PR FixedLinked"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;
    TextEncoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;

                fieldelement(Id; H.Id) { Width = 3; }
                fieldelement(Name; H.Name) { Width = 5; }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
            }
            tableelement(C; "PR Line")
            {

                LinkTable = H;
                LinkFields = ParentId = field(Id);
                fieldelement(CId; C.Id) { Width = 4; }
                fieldelement(Note; C.Note) { Width = 2; }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ':' + Format(C.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78931 "PR FixedSkip"
{
    Direction = Export;
    Format = FixedText;
    UseRequestPage = false;
    TextEncoding = UTF8;

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                MaxOccurs = Once;

                fieldelement(Id; H.Id) { Width = 3; }
                fieldelement(Name; H.Name) { Width = 5; }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                    if H.Id = 1 then
                        currXMLport.Skip();
                end;
            }
            tableelement(C; "PR Line")
            {

                LinkTable = H;
                LinkFields = ParentId = field(Id);
                fieldelement(CId; C.Id) { Width = 4; }
                fieldelement(Note; C.Note) { Width = 2; }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ':' + Format(C.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78932 "PR NestedChildless"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {

                fieldelement(Id; H.Id) { }
                fieldelement(Name; H.Name) { }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) { }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    Log += 'c' + Format(C.Id) + ';';
                end;
            }
                trigger OnAfterGetRecord()
                begin
                    Log += 'h' + Format(H.Id) + ';';
                end;
                        }
        }
    }

    trigger OnPostXmlPort()
    begin
        Log += 'post' + Format(H.Id) + ';';
    end;

    var
        Log: Text;

    procedure GetLog(): Text
    begin
        exit(Log);
    end;
}

xmlport 78933 "PR TextColumnSkip"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) { }
                textelement(T)
                {
                    trigger OnBeforePassVariable()
                    begin
                        T := H.Name;
                        if H.Id = 2 then
                            currXMLport.Skip();
                    end;
                }
                
                
            }
            
        }
    }
    
}

xmlport 78934 "PR TextColumnBreak"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) { }
                textelement(T)
                {
                    trigger OnBeforePassVariable()
                    begin
                        T := H.Name;
                        if H.Id = 2 then
                            currXMLport.Break();
                    end;
                }
                
                
            }
            
        }
    }
    
}

xmlport 78935 "PR TextColumnQuit"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) { }
                textelement(T)
                {
                    trigger OnBeforePassVariable()
                    begin
                        T := H.Name;
                        if H.Id = 2 then
                            currXMLport.Quit();
                    end;
                }
                
                
            }
            
        }
    }
    
}

xmlport 78936 "PR NestedOmittedColumn"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) { trigger OnBeforePassField() begin if H.Id = 2 then currXMLport.Skip(); end; }
                fieldelement(Name; H.Name) { }
                tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                
            }
                
            }
            
        }
    }
    
}

xmlport 78937 "PR EqualSepEmptyPair"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<NewLine>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                
                
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                
            }
        }
    }
    
}

xmlport 78938 "PR OneBadTableSeparator"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '<bogus>';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                
                
            }
            
        }
    }
    
}

xmlport 78939 "PR SecondEmpty"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                
                
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                
            }
        }
    }
    
}

xmlport 78940 "PR SetTableSepSibling"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                
                
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    if C.Id > 0 then
                            currXMLport.TableSeparator := '$';
                end;
            }
        }
    }
    
}

xmlport 78941 "PR SetTableSepNested"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                trigger OnAfterGetRecord()
                begin
                    if C.Id > 0 then
                            currXMLport.TableSeparator := '$';
                end;
            }
                
            }
            
        }
    }
    
}

xmlport 78942 "PR ChildlessRecordSepSet"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) { trigger OnBeforePassField() begin if H.Id = 2 then currXMLport.RecordSeparator := '$'; end; }
                fieldelement(Name; H.Name) { }
                tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) {  }
                fieldelement(Note; C.Note) { }
                
            }
                
            }
            
        }
    }
    
}

xmlport 78943 "PR EqualFieldRecordSep"
{
    Direction = Export;
    Format = VariableText;
    UseRequestPage = false;
    TextEncoding = UTF8;
    FieldDelimiter = '<None>';
    FieldSeparator = ',';
    TableSeparator = '#';
    RecordSeparator = ',';

    schema
    {
        textelement(Root)
        {
            tableelement(H; "PR Head")
            {
                fieldelement(Id; H.Id) {  }
                fieldelement(Name; H.Name) { }
                
                
            }
            tableelement(C; "PR Line")
            {
                LinkTable = H;
                LinkFields = ParentId = field(Id);
                MinOccurs = Zero;
                fieldelement(CId; C.Id) { trigger OnBeforePassField() begin if C.Id = 10 then currXMLport.Break(); end; }
                fieldelement(Note; C.Note) { }
                
            }
        }
    }
    
}
