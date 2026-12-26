// Closes of a page whose ModifyAllowed is false, and the part reads after a host validate: one row per fact of the new conditions.
table 79800 "NR2 T"
{
    fields { field(1; "No"; Integer) { } field(2; D; Text[20]) { } field(3; B; Blob) { } }
    keys { key(PK; "No") { } }
}
table 79801 "NR2 Line"
{
    fields { field(1; "No"; Integer) { } field(2; Kind; Code[10]) { } }
    keys { key(PK; "No") { } }
}
codeunit 79802 "NR2 Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(T: Text) begin Log += T + ';'; end;
    procedure Reset() begin Log := ''; end;
    procedure All(): Text begin exit(Log); end;
}
page 79810 "NR2 Card"
{
    PageType = Card;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } field(N; Rec."No") { Editable = false; } } }
    var Menu: Integer;
}
page 79811 "NR2 List"
{
    PageType = List;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } repeater(R) { field(N; Rec."No") { Editable = false; } } } }
    var Menu: Integer;
}
page 79812 "NR2 ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } field(N; Rec."No") { Editable = false; } } }
    var Menu: Integer;
}
page 79813 "NR2 Document"
{
    PageType = Document;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } field(N; Rec."No") { Editable = false; } } }
    var Menu: Integer;
}
page 79814 "NR2 Card Writes"
{
    PageType = Card;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { trigger OnValidate() var O: OutStream; begin Rec.B.CreateOutStream(O); O.WriteText('x'); end; } field(N; Rec."No") { Editable = false; } } }
    var Menu: Integer;
}
page 79815 "NR2 Sub"
{
    PageType = ListPart;
    SourceTable = "NR2 T";
    ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } repeater(R) { field(N; Rec."No") { Editable = false; } } } }
    var Menu: Integer;
}
page 79816 "NR2 Host"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(N; Rec."No") { Editable = false; } part(Sub; "NR2 Sub") { } } }
}
page 79820 "NR2 Part Both"
{
    PageType = ListPart;
    SourceTable = "NR2 Line";
    Editable = false;
    layout { area(Content) { repeater(R) { field(N; Rec."No") { } field(K; Rec.Kind) { } } } }
    var Log: Codeunit "NR2 Log";
    trigger OnAfterGetRecord() begin Log.Add('R' + Format(Rec."No")); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('C' + Format(Rec."No")); end;
    procedure MoveLast() begin Rec.FindLast(); end;
    procedure FilterOnly() begin Rec.SetRange(Kind, 'Y'); end;
    procedure RunUpdate() begin CurrPage.Update(false); end;
}
page 79821 "NR2 Part NoCurr"
{
    PageType = ListPart;
    SourceTable = "NR2 Line";
    Editable = false;
    layout { area(Content) { repeater(R) { field(N; Rec."No") { } field(K; Rec.Kind) { } } } }
    var Log: Codeunit "NR2 Log";
    trigger OnAfterGetRecord() begin Log.Add('R' + Format(Rec."No")); end;
    procedure MoveLast() begin Rec.FindLast(); end;
    procedure FilterOnly() begin Rec.SetRange(Kind, 'Y'); end;
    procedure RunUpdate() begin CurrPage.Update(false); end;
}
page 79822 "NR2 No Source Part"
{
    PageType = ListPart;
    layout { area(Content) { field(V; V) { } } }
    var V: Integer;
}
page 79830 "NR2 Host Both"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); ShowLines := true; end; } part(Lines; "NR2 Part Both") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
page 79831 "NR2 Host NoCurr"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); ShowLines := true; end; } part(Lines; "NR2 Part NoCurr") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
page 79832 "NR2 Host NoCurr Moved"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); CurrPage.Lines.Page.MoveLast(); ShowLines := true; end; } part(Lines; "NR2 Part NoCurr") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
page 79833 "NR2 Host Code Filter"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); CurrPage.Lines.Page.FilterOnly(); ShowLines := true; end; } part(Lines; "NR2 Part Both") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
page 79834 "NR2 Host Writes"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); Line.Get(2); Line.Kind := 'Z'; Line.Modify(); ShowLines := true; end; } part(Lines; "NR2 Part Both") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
        Line: Record "NR2 Line";
}
page 79835 "NR2 Host NoCurr Update"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); CurrPage.Lines.Page.RunUpdate(); end; } part(Lines; "NR2 Part NoCurr") { Visible = ShowLines; } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
page 79836 "NR2 Host NoSource Beside"
{
    PageType = ListPlus;
    SourceTable = "NR2 T";
    layout { area(Content) { field(Ctl; Ctl) { trigger OnValidate() begin Log.Add('v'); ShowLines := true; end; } part(Lines; "NR2 Part Both") { Visible = ShowLines; } part(Other; "NR2 No Source Part") { } } }
    var
        Log: Codeunit "NR2 Log";
        Ctl: Text[30];
        ShowLines: Boolean;
}
codeunit 79890 "NR2 Tests"
{
    Subtype = Test;
    var
        Log: Codeunit "NR2 Log";
        CloseKind: Text;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Blob_Card_OK_Lookup()
    var
        P: Page "NR2 Card";
        Res: Action;
    begin
        Init();
        CloseKind := 'OK';
        P.LookupMode(true);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure Blob_List_OK_NoLookup()
    var
        P: Page "NR2 List";
        Res: Action;
    begin
        Init();
        CloseKind := 'OK';
        P.LookupMode(false);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HListPlus')]
    procedure Blob_ListPlus_TestClose()
    var
        P: Page "NR2 ListPlus";
        Res: Action;
    begin
        Init();
        CloseKind := 'Close';
        P.LookupMode(true);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Blob_Card_TestClose()
    var
        P: Page "NR2 Card";
        Res: Action;
    begin
        Init();
        CloseKind := 'Close';
        P.LookupMode(false);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HDocument')]
    procedure Blob_Document_OK()
    var
        P: Page "NR2 Document";
        Res: Action;
    begin
        Init();
        CloseKind := 'OK';
        P.LookupMode(true);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HCardWrites')]
    procedure Blob_Card_Written_OK()
    var
        P: Page "NR2 Card Writes";
        Res: Action;
    begin
        Init();
        CloseKind := 'OK';
        P.LookupMode(true);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HHost')]
    procedure Blob_Part_OK()
    var
        P: Page "NR2 Host";
        Res: Action;
    begin
        Init();
        CloseKind := 'OK';
        P.LookupMode(false);
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [ModalPageHandler]
    procedure HCard(var P: TestPage "NR2 Card")
    begin
        P.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HList(var P: TestPage "NR2 List")
    begin
        P.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HListPlus(var P: TestPage "NR2 ListPlus")
    begin
        P.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HDocument(var P: TestPage "NR2 Document")
    begin
        P.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HCardWrites(var P: TestPage "NR2 Card Writes")
    begin
        P.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HHost(var P: TestPage "NR2 Host")
    begin
        P.Sub.M.SetValue(1);
        if CloseKind = 'Close' then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [Test]
    procedure Part_Turn_Both()
    var
        P: TestPage "NR2 Host Both";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_Turn_NoCurr_FirstRow()
    var
        P: TestPage "NR2 Host NoCurr";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_Turn_NoCurr_LaterRow()
    var
        P: TestPage "NR2 Host NoCurr Moved";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_Turn_CodeFilter_NoUpdate()
    var
        P: TestPage "NR2 Host Code Filter";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_Turn_WithWrite_OneRead()
    var
        P: TestPage "NR2 Host Writes";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_NoCurr_Update()
    var
        P: TestPage "NR2 Host NoCurr Update";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    [Test]
    procedure Part_NoSource_Beside()
    var
        P: TestPage "NR2 Host NoSource Beside";
    begin
        Init();
        P.OpenEdit();
        Log.Reset();
        P.Ctl.SetValue('V');
        Error('OBS:%1', Log.All());
    end;

    local procedure Stored(): Text
    var
        T: Record "NR2 T";
    begin
        T.Get(1);
        T.CalcFields(B);
        exit(T.D + ';' + Format(T.B.HasValue()));
    end;

    local procedure Init()
    var
        T: Record "NR2 T";
        L: Record "NR2 Line";
        I: Integer;
    begin
        T.DeleteAll();
        T."No" := 1;
        T.D := 'a';
        T.Insert();
        L.DeleteAll();
        for I := 1 to 3 do begin
            L."No" := I;
            L.Kind := 'Y';
            if I = 1 then
                L.Kind := 'X';
            L.Insert();
        end;
        Commit();
    end;
}
