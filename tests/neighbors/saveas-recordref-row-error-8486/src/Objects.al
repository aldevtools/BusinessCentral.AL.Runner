table 54540 "NB86 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 54541 "NB86 Raiser"
{
    procedure Stop()
    begin
        Error('NB86 stop');
    end;

    procedure StopAfterWrite()
    var
        Row: Record "NB86 Row";
    begin
        Row.Id := 9;
        Row.Insert();
        Error('NB86 stop');
    end;

    procedure StopAtField()
    var
        Row: Record "NB86 Row";
    begin
        Row.Get(2);
        Row.TestField(Name);
    end;
}

report 54542 "NB86 Row Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            var
                Raiser: Codeunit "NB86 Raiser";
            begin
                if Id = 2 then
                    Raiser.Stop();
            end;
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
}

report 54543 "NB86 No Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
}

report 54544 "NB86 Row Write Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            var
                Raiser: Codeunit "NB86 Raiser";
            begin
                if Id = 2 then
                    Raiser.StopAfterWrite();
            end;
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
}

report 54545 "NB86 Row Field Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            var
                Raiser: Codeunit "NB86 Raiser";
            begin
                if Id = 2 then
                    Raiser.StopAtField();
            end;
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
}

report 54546 "NB86 Pre Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
    trigger OnPreReport()
    var
        Raiser: Codeunit "NB86 Raiser";
    begin
        Raiser.Stop();
    end;
}

report 54547 "NB86 Post Error"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }
    trigger OnPostReport()
    var
        Raiser: Codeunit "NB86 Raiser";
    begin
        Raiser.Stop();
    end;
}

report 54548 "NB86 Extended"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            var
                Raiser: Codeunit "NB86 Raiser";
            begin
                if Id = 2 then
                    Raiser.Stop();
            end;
        }
    }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Ext.docx'; } }
}

reportextension 54549 "NB86 Extension" extends "NB86 Extended"
{
    dataset { add(Rows) { column(Name; Name) { } } }
}

report 54550 "NB86 Row Error Page"
{
    UsageCategory = None;
    DefaultRenderingLayout = Doc;
    dataset
    {
        dataitem(Rows; "NB86 Row")
        {
            column(Id; Id) { }

            trigger OnAfterGetRecord()
            var
                Raiser: Codeunit "NB86 Raiser";
            begin
                if Id = 2 then
                    Raiser.Stop();
            end;
        }
    }
    requestpage { layout { area(Content) { field(Flag; Flag) { ApplicationArea = All; } } } }
    rendering { layout(Doc) { Type = Word; LayoutFile = './Nb86Row.docx'; } }

    var
        Flag: Boolean;
}
