// A request page's temporary Rec that holds a filter. No cell serves it: on a later row BC keeps the caller's view
// (al-runner issue 12264), so head keeps main's answer on the first and on a later row.
codeunit 59098 "NB Temp Source Tests"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB Helper";

    [Test]
    [HandlerFunctions('FilteredHandler')]
    procedure TempSourceRecFilteredFirstRow()
    begin
        Run(1);
    end;

    [Test]
    [HandlerFunctions('FilteredHandler')]
    procedure TempSourceRecFilteredSecondRow()
    begin
        Run(2);
    end;

    local procedure Run(Row: Integer)
    var
        Rep: Report "NB Request Temp Filtered";
    begin
        Helper.Seed();
        Rep.Use(Row);
        Rep.Run();
    end;

    [RequestPageHandler]
    procedure FilteredHandler(var Page: TestRequestPage "NB Request Temp Filtered")
    begin
        Page.OK().Invoke();
    end;
}

report 59097 "NB Request Temp Filtered"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        SourceTable = "NB Attr";
        SourceTableTemporary = true;

        trigger OnOpenPage()
        var
            i: Integer;
        begin
            for i := 1 to 2 do begin
                Rec.ID := 10 + i;
                Rec.Name := 'temp';
                Rec.Insert();
            end;
            Rec.SetFilter(ID, '>0');
            Rec.Get(10 + RowNo);
            Rec.Validate(Name, 'new');
        end;
    }

    var
        RowNo: Integer;

    procedure Use(NewRowNo: Integer)
    begin
        RowNo := NewRowNo;
    end;
}
