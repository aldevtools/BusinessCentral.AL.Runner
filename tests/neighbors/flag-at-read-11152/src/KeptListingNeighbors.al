codeunit 79700 "NKL Tests"
{
    Subtype = Test;

    // The first reader of AllObjWithCaption builds the kept listing; a row of another object type, then the pinned columns
    // of a TableData row.
    [Test]
    procedure AllObj_FirstReader_CodeunitRow()
    var
        A: Record AllObjWithCaption;
    begin
        A.Get(A."Object Type"::Codeunit, 79700);
    end;

    [Test]
    procedure AllObj_SecondReader_CodeunitRow()
    var
        A: Record AllObjWithCaption;
    begin
        A.Get(A."Object Type"::Codeunit, 79700);
    end;

    [Test]
    procedure AllObj_ColumnReader_TableDataRow()
    var
        A: Record AllObjWithCaption;
        G: Guid;
    begin
        A.Get(A."Object Type"::TableData, 2000000006);
        G := A."App Package ID";
    end;

    // The order of a capital AE letter is a mark of the build of the listing: every reader takes it.
    [Test]
    procedure Layouts_FirstReader()
    var
        L: Record "Report Layout List";
    begin
        L.SetRange("Report ID", 79701);
        L.FindFirst();
    end;

    [Test]
    procedure Layouts_SecondReader()
    var
        L: Record "Report Layout List";
    begin
        L.SetRange("Report ID", 79701);
        L.FindFirst();
    end;
}

report 79701 "NKL Layouts"
{
    DefaultRenderingLayout = "Alpha";

    dataset
    {
        dataitem(I; Integer) { }
    }
    rendering
    {
        layout("Alpha")
        {
            Type = RDLC;
            LayoutFile = './a.rdlc';
        }
        layout("Ærø")
        {
            Type = RDLC;
            LayoutFile = './b.rdlc';
        }
    }
}
