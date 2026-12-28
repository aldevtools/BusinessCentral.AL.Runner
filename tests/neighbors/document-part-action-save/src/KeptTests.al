// Shapes that keep the earlier answer. They hold what main answers for a shape no probe measured, not a BC result.
// The refused shapes come last: a refusal flags the tests after it.
codeunit 55241 "Neutral Kept Rule Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Kept_Card_Assign_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'K1');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Assign.Invoke();
        Card.Close();
        Check('K1', 'Original', 'Assigned', 1);
    end;

    [Test]
    procedure Kept_Document_Typed_Assign()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Document";
    begin
        Initialize(Row, 'K2');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Assign.Invoke();
        Document.Close();
        Check('K2', 'Typed', 'Assigned', 2);
    end;

    [Test]
    procedure Kept_Card_Typed_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'K3');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Title.SetValue('Typed');
        Card.Calculate.Invoke();
        Card.Close();
        Check('K3', 'Typed', 'Old', 2);
    end;

    [Test]
    procedure Kept_CurrentCard_Calculate_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Current Card";
    begin
        Initialize(Row, 'K4');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        Check('K4', 'Original', 'Old', 1);
    end;

    [Test]
    procedure Kept_Worksheet_WriteSelf_Edit()
    var
        Row: Record "Neutral Rule Row";
        Worksheet: TestPage "Neutral Rule Worksheet";
    begin
        Initialize(Row, 'K5');
        Worksheet.OpenEdit();
        Worksheet.GoToRecord(Row);
        Worksheet.WriteSelf.Invoke();
        Worksheet.Close();
        Check('K5', 'Original', 'By the row', 2);
    end;

    [Test]
    procedure Kept_SavingCard_WriteCopyOpen_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Saving Card";
    begin
        Initialize(Row, 'K6');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.WriteCopyOpen.Invoke();
        Card.Close();
        Check('K6', 'Original', 'Old', 1);
    end;

    // A typed value on a Document opened with OpenView, outside the measured set of triggers.
    [Test]
    procedure Kept_Document_TypedView_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Document";
    begin
        Initialize(Row, 'K7');
        Document.OpenView();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Calculate.Invoke();
        Document.Close();
        Check('K7', 'Typed', 'Old', 1);
    end;

    // OnModifyRecord on a Document without parts, with a typed value: refused.
    [Test]
    procedure Kept_GuardedSoloDocument_Typed_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Guarded Solo Doc";
    begin
        Initialize(Row, 'K8');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Calculate.Invoke();
        Document.Close();
        Check('K8', 'Typed', 'Old', 1);
    end;

    // CurrPage.Update after a typed value on a page with OnFindRecord: refused.
    [Test]
    procedure Kept_ServedDocument_Typed_Update()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Served Document";
    begin
        Initialize(Row, 'K9');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Stay.Invoke();
        Document.Title.AssertEquals('Typed');
        Document.Close();
        Check('K9', 'Typed', 'Old', 1);
    end;

    local procedure Check(Id: Code[10]; WantedTitle: Text; WantedRemark: Text; WantedWrites: Integer)
    var
        Row: Record "Neutral Rule Row";
    begin
        Row.Get(Id);
        Row.TestField(Title, WantedTitle);
        Row.TestField(Remark, WantedRemark);
        Row.TestField(Writes, WantedWrites);
    end;

    local procedure Initialize(var Row: Record "Neutral Rule Row"; Id: Code[10])
    var
        Detail: Record "Neutral Rule Detail";
    begin
        Row.Code := Id;
        Row.Title := 'Original';
        Row.Remark := 'Old';
        Row.Insert();
        Detail."Row Code" := Id;
        Detail.Units := 3;
        Detail.Insert();
        Commit();
    end;
}
