page 53855 "NB Document"
{
    PageType = Document;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 53856 "NB Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
}

page 53857 "NB ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 53858 "NB CardPart"
{
    PageType = CardPart;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 53859 "NB StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 53860 "NB NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

page 53861 "NB RoleCenter"
{
    PageType = RoleCenter;
}

page 53862 "NB ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    layout { area(Content) { } }
}

page 53863 "NB HeadlinePart"
{
    PageType = HeadlinePart;
    layout { area(Content) { } }
}

page 53864 "NB No Page Type"
{
    SourceTable = "NB Row";
    layout { area(Content) { field(Code; Rec.Code) { } } }
}

report 53855 "NB Processing Report"
{
    ProcessingOnly = true;
    dataset { dataitem(I; Integer) { } }
}

report 53856 "NB Plain Report"
{
    dataset { dataitem(I; Integer) { column(Number; Number) { } } }
}

page 53865 "NB ReportPreview"
{
    PageType = ReportPreview;
    layout { area(Content) { } }
}

page 53866 "NB ReportProcessingOnly"
{
    PageType = ReportProcessingOnly;
    layout { area(Content) { } }
}

page 53867 "NB XmlPort"
{
    PageType = XmlPort;
    layout { area(Content) { } }
}
