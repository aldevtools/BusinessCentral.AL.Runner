// Probe app of al-runner issue 11933.
codeunit 50960 "REX Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        Fail: Text;
        Store: Boolean;

    procedure Start(NewFail: Text; NewStore: Boolean)
    begin
        Seen := '';
        Fail := NewFail;
        Store := NewStore;
    end;

    procedure Stores(): Boolean
    begin
        exit(Store);
    end;

    procedure Add(Entry: Text)
    begin
        if not Store then
            Seen += Entry;
    end;

    procedure Take(): Text
    begin
        exit(Seen);
    end;

    procedure FailInPre()
    begin
        if Fail <> 'E' then
            exit;
        Fail := '';
        Error('pre');
    end;

    procedure FailInHandler()
    begin
        if Fail <> 'H' then
            exit;
        Fail := '';
        Error('handler');
    end;
}

report 50961 "REX Ext Report"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Row; "SVX Row") { }
    }
    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Base; Base) { ApplicationArea = All; }
            }
        }
    }

    var
        Base: Integer;
        N: Integer;

    procedure SetN(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure BaseValues(): Text
    begin
        exit('[' + Format(Base) + ';' + Format(N) + ']');
    end;
}

reportextension 50961 "REX Ext Report Ext" extends "REX Ext Report"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
        Log.Add('r' + Values());
        Log.FailInPre();
    end;

    var
        Note: Text[30];
        Log: Codeunit "REX Log";

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;

    procedure Values(): Text
    begin
        exit(BaseValues() + '[' + Note + ']');
    end;
}

report 50962 "REX Own Report"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Row; "SVX Row") { }
    }
    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Base; Base) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Base: Integer;
        N: Integer;
        Note: Text[30];
        Log: Codeunit "REX Log";

    trigger OnPreReport()
    begin
        Log.Add('r' + Values());
        Log.FailInPre();
    end;

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;

    procedure SetN(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure Values(): Text
    begin
        exit('[' + Format(Base) + ';' + Note + ';' + Format(N) + ']');
    end;
}

codeunit 50963 "REX Ext Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "REX Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunHandler_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunPre_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_RunNoPagePre_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalHandler_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalPre_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Run()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Run_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Modal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Modal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_ModalNoPage()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_ModalNoPage_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Execute()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Execute_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Get()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_Get_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_DeletedModal()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure X_ModalNoPagePre_DeletedModal_Set()
    var
        V: Report "REX Ext Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    local procedure Prepare(Fail: Text)
    begin
        DeleteRows();
        Log.Start('', true);
        Report.RunModal(Report::"REX Ext Report");
        Commit();
        Log.Start(Fail, false);
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", 50961);
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        if GetLastErrorText() <> 'end' then
            Log.Add('!' + CopyStr(GetLastErrorText(), 1, 90));
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "REX Ext Report")
    begin
        if Log.Stores() then begin
            RequestPage.Base.SetValue(7);
            RequestPage.Note.SetValue('x');
        end else begin
            Log.Add('H[' + RequestPage.Base.Value() + ';' + RequestPage.Note.Value() + ']');
            Log.FailInHandler();
        end;
        RequestPage.OK().Invoke();
    end;
}

codeunit 50964 "REX Own Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "REX Log";

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunHandler_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunPre_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_RunNoPagePre_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.Run(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalHandler_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('H');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalPre_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Run()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Run_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Run();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Modal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Modal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_ModalNoPage()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_ModalNoPage_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.UseRequestPage(false); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Execute()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Execute_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            V.Execute('');
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Get()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_Get_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            Log.Add('g' + V.Values());
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_DeletedModal()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure S_ModalNoPagePre_DeletedModal_Set()
    var
        V: Report "REX Own Report";
    begin
        Prepare('E');
        asserterror begin
            V.SetNote('c'); V.SetN(5); asserterror begin V.UseRequestPage(false); V.RunModal(); Error('done'); end;
            Log.Add('!' + GetLastErrorText() + '/');
            DeleteRows(); V.RunModal();
            Error('end');
        end;
        Check('?');
    end;

    local procedure Prepare(Fail: Text)
    begin
        DeleteRows();
        Log.Start('', true);
        Report.RunModal(Report::"REX Own Report");
        Commit();
        Log.Start(Fail, false);
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", 50962);
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        if GetLastErrorText() <> 'end' then
            Log.Add('!' + CopyStr(GetLastErrorText(), 1, 90));
        Got := Log.Take();
        if Got <> Expected then
            Error('[[%1]]', Got);
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "REX Own Report")
    begin
        if Log.Stores() then begin
            RequestPage.Base.SetValue(7);
            RequestPage.Note.SetValue('x');
        end else begin
            Log.Add('H[' + RequestPage.Base.Value() + ';' + RequestPage.Note.Value() + ']');
            Log.FailInHandler();
        end;
        RequestPage.OK().Invoke();
    end;
}
