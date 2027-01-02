codeunit 79910 "NSF Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NSF Trace";

    local procedure Initialize()
    var
        Row: Record "NSF Row";
    begin
        Row.DeleteAll();
        Log.Take();
        AddRow(1);
    end;

    local procedure AddRow(No: Integer)
    var
        Row: Record "NSF Row";
    begin
        Row."No." := No;
        Row.Note := 'stored';
        Row.Insert();
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: expected [%2] but was [%3]', What, Want, Got);
    end;

    [Test]
    procedure Main_OpenNew_Value()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenNew();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_CardContent_Value()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_CardContent_Visible()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_CardFactBox_Value()
    var
        Host: TestPage "NSF Card FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_CardFactBox_Visible()
    var
        Host: TestPage "NSF Card FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_ListPlusContent_Value()
    var
        Host: TestPage "NSF ListPlus Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_ListPlusContent_Visible()
    var
        Host: TestPage "NSF ListPlus Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_ListPlusFactBox_Value()
    var
        Host: TestPage "NSF ListPlus FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_ListPlusFactBox_Visible()
    var
        Host: TestPage "NSF ListPlus FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_DocumentContent_Value()
    var
        Host: TestPage "NSF Document Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_DocumentContent_Visible()
    var
        Host: TestPage "NSF Document Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_DocumentFactBox_Value()
    var
        Host: TestPage "NSF Document FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_DocumentFactBox_Visible()
    var
        Host: TestPage "NSF Document FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_Veto()
    var
        Host: TestPage "NSF Veto";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_NoModify()
    var
        Host: TestPage "NSF No Modify";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_PartShown()
    var
        Host: TestPage "NSF Part Shown";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_ComputedSource()
    var
        Host: TestPage "NSF Computed";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_OpenEffect()
    var
        Host: TestPage "NSF Open Effect";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_Worksheet()
    var
        Host: TestPage "NSF Worksheet";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_TwoParts()
    var
        Host: TestPage "NSF Two Parts";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_Editable()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.PartNote.Editable()), 'Yes');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_SameText()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('stored');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_BlankText()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_TwoRows()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        AddRow(2);
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_AfterEditAction()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenView();
        Host.Edit().Invoke();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_AfterHostRead()
    var
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('read', Host.Note.Value(), 'typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_InsertedByTyping()
    var
        Host: TestPage "NSF Numbered";
    begin
        Initialize();
        Host.OpenNew();
        Host.No.SetValue(5);
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_ManyRowsMoved()
    var
        Row: Record "NSF Row";
        Host: TestPage "NSF Card Content";
    begin
        Initialize();
        AddRow(2);
        AddRow(3);
        Host.OpenEdit();
        Row.Get(3);
        Host.GoToRecord(Row);
        Check('before', Host.Note.Value(), 'stored');
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Served_TwoFields()
    var
        Host: TestPage "NSF Two Fields";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Log.Take(), '');
    end;

    [Test]
    procedure Refused_SecondPartVisible()
    var
        Host: TestPage "NSF Two Parts";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('second', Format(Host.Other.Visible()), 'Yes');
    end;
}
