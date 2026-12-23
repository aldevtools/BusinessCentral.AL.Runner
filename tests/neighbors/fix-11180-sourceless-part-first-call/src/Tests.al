codeunit 79910 "NSF Tests"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Row: Record "NSF Row";
        Log: Record "NSF Log";
    begin
        Row.DeleteAll();
        Log.DeleteAll();
        Row."No." := 1;
        Row.Note := 'stored';
        Row.Insert();
    end;

    local procedure Logged() Result: Text
    var
        Log: Record "NSF Log";
    begin
        if Log.FindSet() then
            repeat
                Result += Log.Entry + ';';
            until Log.Next() = 0;
    end;

    local procedure Check(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: expected [%2] but was [%3]', What, Want, Got);
    end;

    [Test]
    procedure CardContent_OpenNew_Value()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenNew();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_Value()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_Visible()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardFactBox_Value()
    var
        Host: TestPage "NSF Card FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardFactBox_Visible()
    var
        Host: TestPage "NSF Card FactBox";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure ListPlus_Value()
    var
        Host: TestPage "NSF ListPlus";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure Document_Visible()
    var
        Host: TestPage "NSF Document";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Visible()), 'Yes');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_Editable()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.PartNote.Editable()), 'Yes');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_PartEditable()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Format(Host.Sub.Editable()), 'Yes');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure Worksheet_Value()
    var
        Host: TestPage "NSF Worksheet";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_AfterEditAction()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenView();
        Host.Edit().Invoke();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_AfterHostRead()
    var
        Host: TestPage "NSF Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('read', Host.Note.Value(), 'typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_TwoParts()
    var
        Host: TestPage "NSF Two Parts";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;

    [Test]
    procedure CardContent_HostOnOpenPage()
    var
        Host: TestPage "NSF Card OnOpen";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Note.SetValue('typed');
        Check('call', Host.Sub.PartNote.Value(), 'note');
        Check('log call', Logged(), '');
    end;
}
