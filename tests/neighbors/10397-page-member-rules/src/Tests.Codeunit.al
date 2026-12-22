codeunit 50150 "NB Page Member Tests"
{
    Subtype = Test;

    [Test]
    procedure OwnPropertiesOnGroupFieldPartSystemPart()
    begin
        Check(Page::"NB Owner Properties", 50101);
    end;

    [Test]
    procedure EditableOnRepeater()
    begin
        Check(Page::"NB Rows Part", 50102);
    end;

    [Test]
    procedure CaptionOnCueGroup()
    begin
        Check(Page::"NB Cue Part", 50103);
    end;

    [Test]
    procedure ViewsOnListAndAddedByItsExtension()
    begin
        Check(Page::"NB Views List", 50104);
    end;

    [Test]
    procedure ViewsOnLowerCaseListPageType()
    begin
        Check(Page::"NB Lower Case List", 50105);
    end;

    [Test]
    procedure EmptyViewsOnCardAndItsExtension()
    begin
        Check(Page::"NB Empty Views Card", 50106);
    end;

    [Test]
    procedure OwnPropertiesOnAreaFixedGridLabelUserControl()
    begin
        Check(Page::"NB Other Members", 50109);
    end;

    [Test]
    procedure NoPageTypeWithoutViews()
    begin
        Check(Page::"NB No Type", 50110);
    end;

    [Test]
    procedure LayoutViewsAddedToListPageOfAnotherApp()
    begin
        Check(Page::"NB Dep Views List", 50201);
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('Page %1 expected, got %2.', Expected, Actual);
    end;
}
