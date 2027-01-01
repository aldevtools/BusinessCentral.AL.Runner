codeunit 95630 "Repro Login Store Tests 1"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;

    [Test]
    procedure ReadsTheStorageOfTheDependency()
    var
        Store: Codeunit "Repro Store At Login";
    begin
        Error('RESULT|cu 95630|%1', Store.Read());
    end;
}

codeunit 95631 "Repro Login Store Tests 2"
{
    Subtype = Test;

    [Test]
    procedure ReadsTheStorageInTheNextCodeunit()
    var
        Store: Codeunit "Repro Store At Login";
    begin
        Error('RESULT|cu 95631|%1', Store.Read());
    end;
}

codeunit 95632 "Repro Login Store No Reader"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}

codeunit 95633 "Repro Login Store Open Page"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothingBesideARunTimeId()
    var
        PageId: Integer;
    begin
        if PageId <> 0 then
            Page.RunModal(PageId);
    end;
}
