codeunit 79940 "NSS Tests"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Row: Record "NSS Row";
        Number: Integer;
    begin
        Row.DeleteAll();
        for Number := 1 to 3 do begin
            Row."No." := Number;
            Row.Note := 'R' + Format(Number);
            Row.Insert();
        end;
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    [Test]
    procedure Served_Document_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Card_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_List_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS List";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_ListPlus_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS ListPlus";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Worksheet_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Worksheet";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Document_GoToKey()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey(3);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_DocumentView_Last()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenView();
        Host.Last();
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_DocumentView_NextPrevious()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenView();
        Host.Next();
        Host.Next();
        Host.Previous();
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_CardView_Last()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenView();
        Host.Last();
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_CardView_NextPrevious()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenView();
        Host.Next();
        Host.Next();
        Host.Previous();
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_ListView_Next()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS List";
    begin
        Initialize();
        Host.OpenView();
        Host.Next();
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Document_ActionRefreshes()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Host.Nothing.Invoke();
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Served_Document_AssertEquals()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Host.Msg.Shown.AssertEquals('R1');
    end;

    [Test]
    procedure Main_Document_OwnUpdateRefreshes()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document Upd";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_CardEdit_Next()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Next();
        Check(Host.Msg.Shown.Value(), 'R2');
    end;

    [Test]
    procedure Main_DocumentView_GoToRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenView();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_ListView_Last()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS List";
    begin
        Initialize();
        Host.OpenView();
        Host.Last();
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Card_HostWrite()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_Filtered()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", '1|3');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Served_Document_UpdateFromAfterGetRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document AGR";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Main_Card_Trapped()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.Trap();
        Row.Get(1);
        Page.Run(Page::"NSS Card", Row);
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Card_WriteThenAction()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Host.Nothing.Invoke();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_HostSaveRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Saves";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_HostUpdateInAfterGetRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Updates";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_HostVisibleFirst()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Check(Format(Host.Note.Visible()), 'Yes');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_WriteWithOnModifyRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Modifies";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('W');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Served_Document_ActionSetsThenMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Sets";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Mark.Invoke();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Main_Document_SetAfterPartUpdate()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Sets After Update";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3b');
    end;

    [Test]
    procedure Main_Document_FailedActionThenMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Fails";
    begin
        Initialize();
        Host.OpenEdit();
        Commit();
        asserterror Host.Fail.Invoke();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_UpdateInFindRecord()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Finds";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Served_Document_WriteThenMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('W');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Document_WriteWithExtensionTrigger()
    var
        Row: Record "NSS Ext Row";
        Host: TestPage "NSS Doc Ext Writes";
        Number: Integer;
    begin
        Row.DeleteAll();
        for Number := 1 to 3 do begin
            Row."No." := Number;
            Row.Note := 'R' + Format(Number);
            Row.Insert();
        end;
        Host.OpenEdit();
        Host.Note.SetValue('W');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;


    [Test]
    procedure Served_Document_CodeVariable()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.CodeShown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Document_OptionVariable()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.OptionShown.Value(), 'One');
    end;

    [Test]
    procedure Served_Document_ArrayElement()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.ElementShown.Value(), 'R1');
    end;

    [Test]
    procedure Served_Document_DateVariable()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.DateShown.Value(), '3/1/2020');
    end;


    [Test]
    procedure Main_Document_OptionAsInteger()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Format(Host.Msg.OptionShown.AsInteger()), '3');
    end;

    [Test]
    procedure Served_Document_WriteWithGlobalSubscriberOff()
    var
        Row: Record "NSS Seeded Row";
        Host: TestPage "NSS Doc Seeded";
    begin
        Host.OpenEdit();
        Host.Note.SetValue('W');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Main_Document_WriteWithGlobalModifyOn()
    var
        Row: Record "NSS Modify Row";
        Host: TestPage "NSS Doc Modify On";
        Number: Integer;
    begin
        for Number := 1 to 3 do begin
            Row."No." := Number;
            Row.Note := 'R' + Format(Number);
            Row.Insert();
        end;
        Host.OpenEdit();
        Host.Note.SetValue('W');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_TrappedOptionAsInteger()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Row.Get(1);
        Host.Trap();
        Page.Run(Page::"NSS Types Document", Row);
        Check(Format(Host.Msg.OptionShown.AsInteger()), '1');
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.OptionShown.Value(), 'Three');
    end;

    [Test]
    procedure Main_Document_EditablePart()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Editable Part";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_DocumentView_CodeAfterLast()
    var
        Host: TestPage "NSS Types Document";
    begin
        Initialize();
        Host.OpenView();
        Host.Last();
        Check(Host.Msg.CodeShown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_ContentPart()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Content Part";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_SavingHostUpdate()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Saving Update";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_PartShownByMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Shows Part";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R2');
    end;

    [Test]
    procedure Main_Document_PartShownByMove_NextMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Shows Part";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Row.Get(3);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R3');
    end;

    [Test]
    procedure Main_Document_PartHiddenByMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Hides Part";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R2');
    end;

    [Test]
    procedure Main_Document_GroupHiddenByMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Hides Group";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R2');
    end;

    [Test]
    procedure Served_Document_FieldVariableTurnsFalse()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Hides Field";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R1');
    end;

    [Test]
    procedure Main_Document_InnerGroupHiddenByMove()
    var
        Row: Record "NSS Row";
        Host: TestPage "NSS Doc Hides Inner Group";
    begin
        Initialize();
        Host.OpenEdit();
        Row.Get(2);
        Host.GoToRecord(Row);
        Check(Host.Msg.Shown.Value(), 'R2');
    end;
}
