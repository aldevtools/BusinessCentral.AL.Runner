page 79840 "NR2 B Card"
{
    PageType = Card; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79841 "NR2 B Document"
{
    PageType = Document; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79842 "NR2 B List"
{
    PageType = List; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } repeater(R) { field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } field(V; RowVar) { } } } }
    var Menu: Integer; RowVar: Integer;
}

page 79843 "NR2 B ListPlus"
{
    PageType = ListPlus; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79844 "NR2 B Worksheet"
{
    PageType = Worksheet; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } repeater(R) { field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } field(V; RowVar) { } } } }
    var Menu: Integer; RowVar: Integer;
}

page 79845 "NR2 B NavigatePage"
{
    PageType = NavigatePage; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79846 "NR2 B StdDlg"
{
    PageType = StandardDialog; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79847 "NR2 B Confirm"
{
    PageType = ConfirmationDialog; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79850 "NR2 B Sub"
{
    PageType = ListPart; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(M; Menu) { } repeater(R) { field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } field(V; RowVar) { } } } }
    var Menu: Integer; RowVar: Integer;
}

page 79851 "NR2 B CSub"
{
    PageType = CardPart; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79852 "NR2 B Host Lines"
{
    PageType = Document; SourceTable = "NR2 T";
    layout { area(Content) { field(N; Rec."No") { Editable = false; } part(Sub; "NR2 B Sub") { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79853 "NR2 B Host CardPart"
{
    PageType = Card; SourceTable = "NR2 T";
    layout { area(Content) { field(N; Rec."No") { Editable = false; } part(Sub; "NR2 B CSub") { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79854 "NR2 B Host Nav"
{
    PageType = NavigatePage; SourceTable = "NR2 T";
    layout { area(Content) { field(N; Rec."No") { Editable = false; } part(Sub; "NR2 B Sub") { } } }
    var Menu: Integer; RowVar: Integer;
}

page 79855 "NR2 B Extended"
{
    PageType = Document; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar) { } field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } } }
    var Menu: Integer; RowVar: Integer;
}

pageextension 79856 "NR2 B Ext" extends "NR2 B Extended"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}

page 79859 "NR2 B XSub"
{
    PageType = ListPart; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field(N; Rec."No") { Editable = false; } field(D; Rec.D) { } field(V; RowVar) { } } } }
    var RowVar: Integer;
}

pageextension 79860 "NR2 B XSub Ext" extends "NR2 B XSub"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}

page 79861 "NR2 B Host XSub"
{
    PageType = Document; SourceTable = "NR2 T";
    layout { area(Content) { field(N; Rec."No") { Editable = false; } part(Sub; "NR2 B XSub") { } } }
}

page 79857 "NR2 B Stream"
{
    PageType = Card; SourceTable = "NR2 T"; ModifyAllowed = false;
    layout { area(Content) { field(V; RowVar)
    {
        trigger OnValidate() var O: OutStream; begin Rec.B.CreateOutStream(O); O.WriteText('new'); end;
    } field(N; Rec."No") { Editable = false; } } }
    var RowVar: Integer;
}

page 79858 "NR2 B Prompt"
{
    PageType = PromptDialog; SourceTable = "NR2 T"; ModifyAllowed = false; Extensible = false;
    layout { area(Content) { field(N; Rec."No") { Editable = false; } field(V; RowVar) { } } }
    var Menu: Integer; RowVar: Integer;
}

codeunit 79891 "NR2 Blob Tests"
{
    Subtype = Test;

    [Test]
    procedure B_Card_V_OK()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.OK().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_V_Cancel()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Cancel().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_V_Close()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_F_OK()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('a');
        P.OK().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_F_Cancel()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('a');
        P.Cancel().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_F_Close()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_R_OK()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.OK().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_R_Cancel()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Cancel().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Card_R_Close()
    var P: TestPage "NR2 B Card";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Document_V_Close()
    var P: TestPage "NR2 B Document";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Document_R_Close()
    var P: TestPage "NR2 B Document";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_List_V_Close()
    var P: TestPage "NR2 B List";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_List_R_Close()
    var P: TestPage "NR2 B List";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_ListPlus_V_Close()
    var P: TestPage "NR2 B ListPlus";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_ListPlus_R_Close()
    var P: TestPage "NR2 B ListPlus";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Worksheet_V_Close()
    var P: TestPage "NR2 B Worksheet";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Worksheet_R_Close()
    var P: TestPage "NR2 B Worksheet";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_NavigatePage_V_Close()
    var P: TestPage "NR2 B NavigatePage";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_NavigatePage_R_Close()
    var P: TestPage "NR2 B NavigatePage";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_StdDlg_V_Close()
    var P: TestPage "NR2 B StdDlg";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_StdDlg_R_Close()
    var P: TestPage "NR2 B StdDlg";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Confirm_V_Close()
    var P: TestPage "NR2 B Confirm";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Type_Confirm_R_Close()
    var P: TestPage "NR2 B Confirm";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_ListPart_V_Close()
    var P: TestPage "NR2 B Host Lines";
    begin
        Init();
        P.OpenEdit();
        P.Sub.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_ListPart_F_Close()
    var P: TestPage "NR2 B Host Lines";
    begin
        Init();
        P.OpenEdit();
        P.Sub.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_ListPart_R_Close()
    var P: TestPage "NR2 B Host Lines";
    begin
        Init();
        P.OpenEdit();
        P.Sub.D.SetValue('b'); P.Sub.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_CardPart_V_Close()
    var P: TestPage "NR2 B Host CardPart";
    begin
        Init();
        P.OpenEdit();
        P.Sub.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_CardPart_F_Close()
    var P: TestPage "NR2 B Host CardPart";
    begin
        Init();
        P.OpenEdit();
        P.Sub.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_CardPart_R_Close()
    var P: TestPage "NR2 B Host CardPart";
    begin
        Init();
        P.OpenEdit();
        P.Sub.D.SetValue('b'); P.Sub.D.SetValue('a');
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Stream_Close()
    var P: TestPage "NR2 B Stream";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_Stream_OK()
    var P: TestPage "NR2 B Stream";
    begin
        Init();
        P.OpenEdit();
        P.V.SetValue(1);
        P.OK().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_R_Next_V_OK()
    var P: TestPage "NR2 B List";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Next(); P.V.SetValue(1);
        P.OK().Invoke();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    procedure B_R_Next_V_Close()
    var P: TestPage "NR2 B List";
    begin
        Init();
        P.OpenEdit();
        P.D.SetValue('b'); P.D.SetValue('a');
        P.Next(); P.V.SetValue(1);
        P.Close();
        Error('OBS:ran;%1', Stored());
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure M_Card_Close()
    var P: Page "NR2 B Card"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HDocument')]
    procedure M_Document_Close()
    var P: Page "NR2 B Document"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure M_List_Close()
    var P: Page "NR2 B List"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HListPlus')]
    procedure M_ListPlus_Close()
    var P: Page "NR2 B ListPlus"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HWorksheet')]
    procedure M_Worksheet_Close()
    var P: Page "NR2 B Worksheet"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HNavigatePage')]
    procedure M_NavigatePage_Close()
    var P: Page "NR2 B NavigatePage"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HStdDlg')]
    procedure M_StdDlg_Close()
    var P: Page "NR2 B StdDlg"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HConfirm')]
    procedure M_Confirm_Close()
    var P: Page "NR2 B Confirm"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure M_Card_Static_Close()
    var Res: Action;
    begin
        Init();
        Res := Page.RunModal(Page::"NR2 B Card");
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HDocument')]
    procedure M_Document_Static_Close()
    var Res: Action;
    begin
        Init();
        Res := Page.RunModal(Page::"NR2 B Document");
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HNavPart')]
    procedure M_NavPart_Close()
    var P: Page "NR2 B Host Nav"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HDocPart')]
    procedure M_DocPart_Close()
    var P: Page "NR2 B Host Lines"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HDocPart')]
    procedure M_DocPart_Static_Close()
    var Res: Action;
    begin
        Init();
        Res := Page.RunModal(Page::"NR2 B Host Lines");
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HPrompt')]
    procedure M_Prompt_Close()
    var P: Page "NR2 B Prompt"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [Test]
    [HandlerFunctions('HPromptOK')]
    procedure M_Prompt_OK()
    var P: Page "NR2 B Prompt"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [ModalPageHandler]
    procedure HCard(var P: TestPage "NR2 B Card")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HDocument(var P: TestPage "NR2 B Document")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HList(var P: TestPage "NR2 B List")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HListPlus(var P: TestPage "NR2 B ListPlus")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HWorksheet(var P: TestPage "NR2 B Worksheet")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HNavigatePage(var P: TestPage "NR2 B NavigatePage")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HStdDlg(var P: TestPage "NR2 B StdDlg")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HConfirm(var P: TestPage "NR2 B Confirm")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HNavPart(var P: TestPage "NR2 B Host Nav")
    begin
        P.Sub.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HDocPart(var P: TestPage "NR2 B Host Lines")
    begin
        P.Sub.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HPrompt(var P: TestPage "NR2 B Prompt")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [ModalPageHandler]
    procedure HPromptOK(var P: TestPage "NR2 B Prompt")
    begin
        P.V.SetValue(1);
        P.OK().Invoke();
    end;

    local procedure Init()
    var T: Record "NR2 T";
    begin
        T.DeleteAll();
        T."No" := 1; T.D := 'a'; T.Insert();
        T."No" := 2; T.Insert();
        Commit();
    end;

    local procedure Stored(): Text
    var T: Record "NR2 T";
    begin
        T.Get(1);
        T.CalcFields(B);
        exit(T.D + ';' + Format(T.B.HasValue()));
    end;
}

codeunit 79892 "NR2 Blob Ext Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HExt')]
    procedure M_Extended_Close()
    var P: Page "NR2 B Extended"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [ModalPageHandler]
    procedure HExt(var P: TestPage "NR2 B Extended")
    begin
        P.V.SetValue(1);
        P.Close();
    end;

    [Test]
    [HandlerFunctions('HXSub')]
    procedure M_ExtPart_Close()
    var P: Page "NR2 B Host XSub"; Res: Action;
    begin
        Init();
        Res := P.RunModal();
        Error('OBS:%1;%2', Format(Res), Stored());
    end;

    [ModalPageHandler]
    procedure HXSub(var P: TestPage "NR2 B Host XSub")
    begin
        P.Sub.V.SetValue(1);
        P.Close();
    end;

    local procedure Init()
    var T: Record "NR2 T";
    begin
        T.DeleteAll();
        T."No" := 1; T.D := 'a'; T.Insert();
        T."No" := 2; T.Insert();
        Commit();
    end;

    local procedure Stored(): Text
    var T: Record "NR2 T";
    begin
        T.Get(1);
        T.CalcFields(B);
        exit(T.D + ';' + Format(T.B.HasValue()));
    end;
}
