table 50150 "PE Row"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50151 "PE Log"
{
    SingleInstance = true;
    var
        Txt: Text;
        Arm: Text;
        Saved: Dictionary of [Text, Text];

    procedure Reset(NewArm: Text)
    begin
        Txt := '';
        Arm := NewArm;
    end;

    procedure Add(Name: Text)
    begin
        Txt += Name + ';';
    end;

    procedure Hit(Name: Text)
    begin
        Add(Name);
        if Arm = Name then
            Error('raise %1', Name);
    end;

    procedure Armed(Name: Text): Boolean
    begin
        exit(Arm = Name);
    end;

    procedure Save(Cell: Text)
    begin
        Add('T:end');
        Saved.Add(Cell, Txt);
    end;

    procedure Report(Cell: Text): Text
    var
        Row: Record "PE Row";
        Before: Text;
    begin
        if Saved.Get(Cell, Before) then;
        if Row.Get('A') then;
        exit('open=' + Before + ' | end=' + CopyStr(Txt, StrLen(Before) + 1) + ' | name=' + Row.Name);
    end;

    [EventSubscriber(ObjectType::Page, Page::"PE Part", OnQueryClosePageEvent, '', false, false)]
    local procedure PartQc(var AllowClose: Boolean)
    begin
        Hit('p.sub.qclose');
        if Arm = 'p.sub.false' then
            AllowClose := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PE Part", OnClosePageEvent, '', false, false)]
    local procedure PartClose()
    begin
        Hit('p.sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PE Host", OnQueryClosePageEvent, '', false, false)]
    local procedure HostQc()
    begin
        Add('h.sub.qclose');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PE Host", OnClosePageEvent, '', false, false)]
    local procedure HostClose()
    begin
        Add('h.sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PE Bare Host", OnClosePageEvent, '', false, false)]
    local procedure BareClose()
    begin
        Add('h.sub.close');
    end;
}

page 50152 "PE Part"
{
    PageType = CardPart;
    SourceTable = "PE Row";
    layout { area(Content) { field(Name; Rec.Name) { ApplicationArea = All; } } }

    var
        Log: Codeunit "PE Log";

    trigger OnModifyRecord(): Boolean
    begin
        Log.Hit('p.mod');
        exit(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Hit('p.qc');
        exit(not Log.Armed('p.qc.false'));
    end;

    trigger OnClosePage()
    begin
        Log.Hit('p.close');
    end;
}

page 50153 "PE Host"
{
    PageType = Card;
    SourceTable = "PE Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Sub; "PE Part") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "PE Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('h.qc');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('h.close');
    end;
}

// No close trigger of its own.
page 50154 "PE Bare Host"
{
    PageType = Document;
    SourceTable = "PE Row";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Sub; "PE Part") { ApplicationArea = All; }
        }
    }
}

codeunit 50155 "R2 H5 Parts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PE Log";

    local procedure Seed(Arm: Text)
    var
        Row: Record "PE Row";
    begin
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Name := 'one';
        Row.Insert();
        Commit();
        Log.Reset(Arm);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "PE Host")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "PE Bare Host")
    begin
        Host.Close();
    end;

    [Test]
    procedure A_Card_end_none()
    var
        Host: TestPage "PE Host";
    begin
        Seed('none');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_none');
    end;

    [Test]
    procedure B_Card_end_none()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_none');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close; | name=one' then
            Error('Card_end_none: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_qc()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.qc');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_qc');
    end;

    [Test]
    procedure B_Card_end_p_qc()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_qc');
        if Got <> 'open=T:open;T:end; | end=p.qc; | name=one' then
            Error('Card_end_p_qc: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_qc_false()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.qc.false');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_qc_false');
    end;

    [Test]
    procedure B_Card_end_p_qc_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_qc_false');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Card_end_p_qc_false: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_sub_qclose()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.qclose');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_sub_qclose');
    end;

    [Test]
    procedure B_Card_end_p_sub_qclose()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_sub_qclose');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Card_end_p_sub_qclose: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_close()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.close');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_close');
    end;

    [Test]
    procedure B_Card_end_p_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_close');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;h.close;h.sub.close; | name=one' then
            Error('Card_end_p_close: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_sub_close()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.close');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_sub_close');
    end;

    [Test]
    procedure B_Card_end_p_sub_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_sub_close');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close; | name=one' then
            Error('Card_end_p_sub_close: %1', Got);
    end;

    [Test]
    procedure A_Card_end_p_sub_false()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.false');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Card_end_p_sub_false');
    end;

    [Test]
    procedure B_Card_end_p_sub_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_p_sub_false');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Card_end_p_sub_false: %1', Got);
    end;

    [Test]
    procedure A_Card_end_value()
    var
        Host: TestPage "PE Host";
    begin
        Seed('value');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        Log.Save('Card_end_value');
    end;

    [Test]
    procedure B_Card_end_value()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_value');
        if Got <> 'open=T:open;T:end; | end=p.mod;p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close; | name=two' then
            Error('Card_end_value: %1', Got);
    end;

    [Test]
    procedure A_Card_end_value_p_mod()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.mod');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        Log.Save('Card_end_value_p_mod');
    end;

    [Test]
    procedure B_Card_end_value_p_mod()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_end_value_p_mod');
        if Got <> 'open=T:open;T:end; | end=p.mod; | name=one' then
            Error('Card_end_value_p_mod: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_none()
    var
        Host: TestPage "PE Host";
    begin
        Seed('none');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_none');
    end;

    [Test]
    procedure B_Card_tpclose_none()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_none');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close;T:close.ok;T:end; | end= | name=one' then
            Error('Card_tpclose_none: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_qc()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.qc');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_qc');
    end;

    [Test]
    procedure B_Card_tpclose_p_qc()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_qc');
        if Got <> 'open=T:open;p.qc;T:close.err=Unhandled UI: Message raise p.qc;T:end; | end= | name=one' then
            Error('Card_tpclose_p_qc: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_qc_false()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.qc.false');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_qc_false');
    end;

    [Test]
    procedure B_Card_tpclose_p_qc_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_qc_false');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.ok;T:end; | end= | name=one' then
            Error('Card_tpclose_p_qc_false: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_sub_qclose()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.qclose');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_sub_qclose');
    end;

    [Test]
    procedure B_Card_tpclose_p_sub_qclose()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_sub_qclose');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.err=Unhandled UI: Message raise p.sub.qclose;T:end; | end= | name=one' then
            Error('Card_tpclose_p_sub_qclose: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_close()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.close');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_close');
    end;

    [Test]
    procedure B_Card_tpclose_p_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_close');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;h.close;h.sub.close;T:close.err=One or more errors occurred while closing the page.\\raise p.close;T:end; | end= | name=one' then
            Error('Card_tpclose_p_close: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_sub_close()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.close');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_sub_close');
    end;

    [Test]
    procedure B_Card_tpclose_p_sub_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_sub_close');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close;T:close.err=One or more errors occurred while closing the page.\\raise p.sub.close;T:end; | end= | name=one' then
            Error('Card_tpclose_p_sub_close: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_p_sub_false()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.sub.false');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_p_sub_false');
    end;

    [Test]
    procedure B_Card_tpclose_p_sub_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_p_sub_false');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.ok;T:end; | end= | name=one' then
            Error('Card_tpclose_p_sub_false: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_value()
    var
        Host: TestPage "PE Host";
    begin
        Seed('value');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_value');
    end;

    [Test]
    procedure B_Card_tpclose_value()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_value');
        if Got <> 'open=T:open;p.mod;p.qc;p.sub.qclose;h.qc;h.sub.qclose;p.close;p.sub.close;h.close;h.sub.close;T:close.ok;T:end; | end= | name=two' then
            Error('Card_tpclose_value: %1', Got);
    end;

    [Test]
    procedure A_Card_tpclose_value_p_mod()
    var
        Host: TestPage "PE Host";
    begin
        Seed('p.mod');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        ClearLastError();
        if TryCloseCard(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Card_tpclose_value_p_mod');
    end;

    [Test]
    procedure B_Card_tpclose_value_p_mod()
    var
        Got: Text;
    begin
        Got := Log.Report('Card_tpclose_value_p_mod');
        if Got <> 'open=T:open;p.mod;T:close.err=raise p.mod;T:end; | end= | name=one' then
            Error('Card_tpclose_value_p_mod: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_none()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('none');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_none');
    end;

    [Test]
    procedure B_Doc_end_none()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_none');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close; | name=one' then
            Error('Doc_end_none: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_qc()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.qc');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_qc');
    end;

    [Test]
    procedure B_Doc_end_p_qc()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_qc');
        if Got <> 'open=T:open;T:end; | end=p.qc; | name=one' then
            Error('Doc_end_p_qc: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_qc_false()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.qc.false');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_qc_false');
    end;

    [Test]
    procedure B_Doc_end_p_qc_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_qc_false');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Doc_end_p_qc_false: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_sub_qclose()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.qclose');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_sub_qclose');
    end;

    [Test]
    procedure B_Doc_end_p_sub_qclose()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_sub_qclose');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Doc_end_p_sub_qclose: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_close()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.close');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_close');
    end;

    [Test]
    procedure B_Doc_end_p_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_close');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;p.close;h.sub.close; | name=one' then
            Error('Doc_end_p_close: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_sub_close()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.close');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_sub_close');
    end;

    [Test]
    procedure B_Doc_end_p_sub_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_sub_close');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close; | name=one' then
            Error('Doc_end_p_sub_close: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_p_sub_false()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.false');
        Host.OpenView();
        Log.Add('T:open');
        Log.Save('Doc_end_p_sub_false');
    end;

    [Test]
    procedure B_Doc_end_p_sub_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_p_sub_false');
        if Got <> 'open=T:open;T:end; | end=p.qc;p.sub.qclose; | name=one' then
            Error('Doc_end_p_sub_false: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_value()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('value');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        Log.Save('Doc_end_value');
    end;

    [Test]
    procedure B_Doc_end_value()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_value');
        if Got <> 'open=T:open;T:end; | end=p.mod;p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close; | name=two' then
            Error('Doc_end_value: %1', Got);
    end;

    [Test]
    procedure A_Doc_end_value_p_mod()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.mod');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        Log.Save('Doc_end_value_p_mod');
    end;

    [Test]
    procedure B_Doc_end_value_p_mod()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_end_value_p_mod');
        if Got <> 'open=T:open;T:end; | end=p.mod; | name=one' then
            Error('Doc_end_value_p_mod: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_none()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('none');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_none');
    end;

    [Test]
    procedure B_Doc_tpclose_none()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_none');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close;T:close.ok;T:end; | end= | name=one' then
            Error('Doc_tpclose_none: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_qc()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.qc');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_qc');
    end;

    [Test]
    procedure B_Doc_tpclose_p_qc()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_qc');
        if Got <> 'open=T:open;p.qc;T:close.err=Unhandled UI: Message raise p.qc;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_qc: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_qc_false()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.qc.false');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_qc_false');
    end;

    [Test]
    procedure B_Doc_tpclose_p_qc_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_qc_false');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.ok;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_qc_false: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_sub_qclose()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.qclose');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_sub_qclose');
    end;

    [Test]
    procedure B_Doc_tpclose_p_sub_qclose()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_sub_qclose');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.err=Unhandled UI: Message raise p.sub.qclose;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_sub_qclose: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_close()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.close');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_close');
    end;

    [Test]
    procedure B_Doc_tpclose_p_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_close');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;p.close;h.sub.close;T:close.err=One or more errors occurred while closing the page.\\raise p.close;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_close: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_sub_close()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.close');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_sub_close');
    end;

    [Test]
    procedure B_Doc_tpclose_p_sub_close()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_sub_close');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close;T:close.err=One or more errors occurred while closing the page.\\raise p.sub.close;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_sub_close: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_p_sub_false()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.sub.false');
        Host.OpenView();
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_p_sub_false');
    end;

    [Test]
    procedure B_Doc_tpclose_p_sub_false()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_p_sub_false');
        if Got <> 'open=T:open;p.qc;p.sub.qclose;T:close.ok;T:end; | end= | name=one' then
            Error('Doc_tpclose_p_sub_false: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_value()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('value');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_value');
    end;

    [Test]
    procedure B_Doc_tpclose_value()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_value');
        if Got <> 'open=T:open;p.mod;p.qc;p.sub.qclose;p.close;p.sub.close;h.sub.close;T:close.ok;T:end; | end= | name=two' then
            Error('Doc_tpclose_value: %1', Got);
    end;

    [Test]
    procedure A_Doc_tpclose_value_p_mod()
    var
        Host: TestPage "PE Bare Host";
    begin
        Seed('p.mod');
        Host.OpenEdit();
        Host.Sub.Name.SetValue('two');
        Log.Add('T:open');
        ClearLastError();
        if TryCloseDoc(Host) then
            Log.Add('T:close.ok')
        else
            Log.Add('T:close.err=' + GetLastErrorText());
        Log.Save('Doc_tpclose_value_p_mod');
    end;

    [Test]
    procedure B_Doc_tpclose_value_p_mod()
    var
        Got: Text;
    begin
        Got := Log.Report('Doc_tpclose_value_p_mod');
        if Got <> 'open=T:open;p.mod;T:close.err=raise p.mod;T:end; | end= | name=one' then
            Error('Doc_tpclose_value_p_mod: %1', Got);
    end;
}
