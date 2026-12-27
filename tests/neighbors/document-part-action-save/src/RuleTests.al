// Writes counts OnModify runs: the writes of the action plus the saves of the client.
// The tests under "Keeps the earlier answer" hold what main answers for a shape no probe measured, not a BC result.
codeunit 55240 "Neutral Rule Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Card_Calculate_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A1');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        Check('A1', 'Original', 'Old', 0);
    end;

    [Test]
    procedure Card_Calculate_View()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A2');
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.Close();
        Check('A2', 'Original', 'Old', 0);
    end;

    [Test]
    procedure Card_WriteCopy_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A3');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.WriteCopy.Invoke();
        Card.Remark.AssertEquals('By the copy');
        Card.Close();
        Check('A3', 'Original', 'By the copy', 1);
    end;

    [Test]
    procedure Card_WriteCopyOpen_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A4');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.WriteCopyOpen.Invoke();
        Card.Remark.AssertEquals('By the copy');
        Card.Close();
        Check('A4', 'Original', 'By the copy', 1);
    end;

    [Test]
    procedure Card_WriteSelf_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A5');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.WriteSelf.Invoke();
        Card.Close();
        Check('A5', 'Original', 'By the row', 1);
    end;

    [Test]
    procedure Card_Assign_View()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Card";
    begin
        Initialize(Row, 'A6');
        Card.OpenView();
        Card.GoToRecord(Row);
        Card.Assign.Invoke();
        Card.Close();
        Check('A6', 'Original', 'Old', 0);
    end;

    [Test]
    procedure List_Calculate_Edit()
    var
        Row: Record "Neutral Rule Row";
        ListPage: TestPage "Neutral Rule List";
    begin
        Initialize(Row, 'B1');
        ListPage.OpenEdit();
        ListPage.GoToRecord(Row);
        ListPage.Calculate.Invoke();
        ListPage.Close();
        Check('B1', 'Original', 'Old', 0);
    end;

    [Test]
    procedure List_WriteCopy_Edit()
    var
        Row: Record "Neutral Rule Row";
        ListPage: TestPage "Neutral Rule List";
    begin
        Initialize(Row, 'B2');
        ListPage.OpenEdit();
        ListPage.GoToRecord(Row);
        ListPage.WriteCopy.Invoke();
        ListPage.Close();
        Check('B2', 'Original', 'By the copy', 1);
    end;

    [Test]
    procedure List_WriteSelf_View()
    var
        Row: Record "Neutral Rule Row";
        ListPage: TestPage "Neutral Rule List";
    begin
        Initialize(Row, 'B3');
        ListPage.OpenView();
        ListPage.GoToRecord(Row);
        ListPage.WriteSelf.Invoke();
        ListPage.Close();
        Check('B3', 'Original', 'By the row', 1);
    end;

    [Test]
    procedure Worksheet_Calculate_Edit()
    var
        Row: Record "Neutral Rule Row";
        Worksheet: TestPage "Neutral Rule Worksheet";
    begin
        Initialize(Row, 'C1');
        Worksheet.OpenEdit();
        Worksheet.GoToRecord(Row);
        Worksheet.Calculate.Invoke();
        Worksheet.Close();
        Check('C1', 'Original', 'Old', 0);
    end;

    [Test]
    procedure Document_Assign_View()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Document";
    begin
        Initialize(Row, 'D1');
        Document.OpenView();
        Document.GoToRecord(Row);
        Document.Assign.Invoke();
        Document.Close();
        Check('D1', 'Original', 'Old', 0);
    end;

    [Test]
    procedure Document_Typed_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Document";
    begin
        Initialize(Row, 'D2');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Calculate.Invoke();
        Document.Title.AssertEquals('Typed');
        Document.Close();
        Check('D2', 'Typed', 'Old', 1);
    end;

    [Test]
    procedure Document_Typed_WriteSelf()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Document";
    begin
        Initialize(Row, 'D3');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.WriteSelf.Invoke();
        Document.Close();
        Check('D3', 'Typed', 'By the row', 2);
    end;

    [Test]
    [HandlerFunctions('StoredTitleIsTyped')]
    procedure CurrentDocument_Typed_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Current Document";
    begin
        Initialize(Row, 'E1');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Calculate.Invoke();
        Document.Title.AssertEquals('Typed');
        Document.Close();
        Check('E1', 'Typed', 'Old', 1);
    end;

    [Test]
    [HandlerFunctions('StoredTitleIsTyped')]
    procedure CurrentDocument_Typed_WriteCopy()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Current Document";
    begin
        Initialize(Row, 'E2');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.WriteCopy.Invoke();
        Document.Close();
        Check('E2', 'Typed', 'By the copy', 2);
    end;

    [Test]
    procedure ServedDocument_Typed_Calculate()
    var
        Row: Record "Neutral Rule Row";
        Document: TestPage "Neutral Rule Served Document";
    begin
        Initialize(Row, 'F1');
        Document.OpenEdit();
        Document.GoToRecord(Row);
        Document.Title.SetValue('Typed');
        Document.Calculate.Invoke();
        Document.Title.AssertEquals('Typed');
        Document.Close();
        Check('F1', 'Typed', 'Old', 1);
    end;

    [Test]
    procedure SavingCard_Calculate_Edit()
    var
        Row: Record "Neutral Rule Row";
        Card: TestPage "Neutral Rule Saving Card";
    begin
        Initialize(Row, 'G1');
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Card.Calculate.Invoke();
        Card.PageSaves.AssertEquals(0);
        Card.Close();
        Check('G1', 'Original', 'Old', 0);
    end;

    // Keeps the earlier answer.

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

    [MessageHandler]
    procedure StoredTitleIsTyped(Message: Text[1024])
    begin
        if Message <> 'Typed' then
            Error('The row held %1 when the action started.', Message);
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
