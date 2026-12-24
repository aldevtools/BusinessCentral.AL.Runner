// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: "CKK Row" (table 86270), "CNC Reg Entry", "CNC U" and "CNC I" (86890 to 86893), "CNC Holder Real" (86910);
// own objects 84843 to 84858
// Probe: does any call between a [Test] method and the public procedure of a library codeunit change the ClearAll of a
// never-called register that the library's holder reaches ("CNC Holder Real", the path of "CNP Path Test" 88422)? Each
// object here is one kind of caller, and each calls the library "CNP Call Library" itself: procedures of a table (stored and
// temporary record), table extension, page, page extension, report, report extension, xmlport, query, SingleInstance
// codeunit, codeunit with a TableNo, codeunit with Subtype Normal, a codeunit through an interface; OnRun; table, field, page,
// report, xmlport and query triggers; event subscribers; one full chain of five kinds. The cells are in "CNP Call Kind Test"
// (84855) and "CNP Call Open Test" (84856). al-runner issues 10622 and 11337.
// local object: the calls under test are those of these objects themselves, and the library commits before it runs the holder.
// A trigger or subscriber calls the library only when the test armed its name in "CNP Call Switch", once.
// singleinstance-shared-on-purpose: one cell has another test codeunit between the [Test] method and the library, so both test
// codeunits reach the log "CNP Call Spy" and the switch; "CNP Call Check".Start resets both before every step of every cell.
// BC versions: 27, 28, 29
interface "CNP Call Poster"
{
    procedure PostPick();
}

enum 84843 "CNP Call Posters" implements "CNP Call Poster"
{
    value(0; Relay)
    {
        Implementation = "CNP Call Poster" = "CNP Call Relay";
    }
}

codeunit 84843 "CNP Call Library" implements "CNP Call Poster"
{
    procedure PostPick()
    begin
        DoPostPick();
    end;

    procedure PostPickThenError()
    begin
        DoPostPick();
        Error('after the holder');
    end;

    local procedure DoPostPick()
    var
        Row: Record "CKK Row" temporary;
        Spy: Codeunit "CNP Call Spy";
    begin
        Row."No." := 1;
        Row.Insert();
        Spy.Put('result', Format(RunPick(Row), 0, 9));
    end;

    local procedure RunPick(var Row: Record "CKK Row") Success: Boolean
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Call Spy";
    begin
        Clear(WhseActivityPost);
        WhseActivityPost.SetMode(Spy.Mode(), false);
        Commit();
        Success := WhseActivityPost.Run(Row);
        Spy.Put('owner', WhseActivityPost.OwnerState());
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('after', WhseActivityPost.State());
        if Spy.After() then begin
            WhseActivityPost.RunReg();
            Spy.Put('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;
}

codeunit 84844 "CNP Call Library Global"
{
    var
        WhseActivityPost: Codeunit "CNC Holder Real";

    procedure PostPick()
    var
        Row: Record "CKK Row" temporary;
        Spy: Codeunit "CNP Call Spy";
        Success: Boolean;
    begin
        Row."No." := 1;
        Row.Insert();
        Clear(WhseActivityPost);
        WhseActivityPost.SetMode(Spy.Mode(), false);
        Commit();
        Success := WhseActivityPost.Run(Row);
        Spy.Put('result', Format(Success, 0, 9));
        Spy.Put('owner', WhseActivityPost.OwnerState());
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('after', WhseActivityPost.State());
        if Spy.After() then begin
            WhseActivityPost.RunReg();
            Spy.Put('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;
}

codeunit 84845 "CNP Call Switch"
{
    SingleInstance = true;

    var
        Armed: Text;

    procedure Arm(Name: Text)
    begin
        Armed := Name;
    end;

    procedure At(Name: Text): Boolean
    begin
        if Armed <> Name then
            exit(false);
        Armed := '';
        exit(true);
    end;
}

codeunit 84858 "CNP Call Spy"
{
    SingleInstance = true;

    var
        Views: Dictionary of [Text, Text];
        RunMode: Integer;

    procedure Reset(NewMode: Integer)
    begin
        Clear(Views);
        RunMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(RunMode);
    end;

    procedure After(): Boolean
    begin
        exit(RunMode = 2);
    end;

    procedure Put(Name: Text; Value: Text)
    begin
        Views.Set(Name, Value);
    end;

    procedure View(Name: Text): Text
    begin
        if Views.ContainsKey(Name) then
            exit(Views.Get(Name));
        exit('<none>');
    end;
}

codeunit 84846 "CNP Call Single"
{
    SingleInstance = true;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84847 "CNP Call TableNo"
{
    TableNo = "CKK Row";

    trigger OnRun()
    begin
        PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84848 "CNP Call Run"
{
    trigger OnRun()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84849 "CNP Call Normal"
{
    Subtype = Normal;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84850 "CNP Call Relay" implements "CNP Call Poster"
{
    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure PostPickCollecting()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84851 "CNP Call Finalize" implements "CNP Call Poster"
{
    procedure PostPick()
    var
        Journal: Record "CNP Call Journal";
    begin
        Journal.PostPick();
    end;
}

table 84843 "CNP Call Journal"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Data; Blob) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

table 84844 "CNP Call Argument"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 84844 "CNP Call Argument Ext" extends "CNP Call Argument"
{
    var
        Poster: Interface "CNP Call Poster";

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;

    procedure PostPickThroughLocalInterface()
    var
        Relay: Codeunit "CNP Call Relay";
        LocalPoster: Interface "CNP Call Poster";
    begin
        LocalPoster := Relay;
        LocalPoster.PostPick();
    end;

    procedure PostPickThroughGlobalInterface()
    var
        Relay: Codeunit "CNP Call Relay";
    begin
        Poster := Relay;
        Poster.PostPick();
    end;

    procedure PostChain()
    var
        Finalize: Codeunit "CNP Call Finalize";
    begin
        Poster := Finalize;
        Poster.PostPick();
    end;

    procedure PostChainThenError()
    var
        Finalize: Codeunit "CNP Call Finalize";
    begin
        Poster := Finalize;
        Poster.PostPick();
        Error('after the holder');
    end;
}

table 84845 "CNP Call Trigger"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Txt; Text[30])
        {
            trigger OnValidate()
            var
                Library: Codeunit "CNP Call Library";
                Switch: Codeunit "CNP Call Switch";
            begin
                if Switch.At('FieldOnValidate') then
                    Library.PostPick();
            end;
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnInsert') then
            Library.PostPick();
    end;

    trigger OnModify()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnModify') then
            Library.PostPick();
    end;

    trigger OnDelete()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnDelete') then
            Library.PostPick();
    end;

    trigger OnRename()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnRename') then
            Library.PostPick();
    end;
}

tableextension 84845 "CNP Call Trigger Ext" extends "CNP Call Trigger"
{
    fields
    {
        modify(Txt)
        {
            trigger OnAfterValidate()
            var
                Library: Codeunit "CNP Call Library";
                Switch: Codeunit "CNP Call Switch";
            begin
                if Switch.At('ExtOnAfterValidate') then
                    Library.PostPick();
            end;
        }
    }

    trigger OnAfterInsert()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('ExtOnAfterInsert') then
            Library.PostPick();
    end;
}

page 84843 "CNP Call Page"
{
    PageType = Card;
    SourceTable = "CNP Call Journal";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Txt; Rec.Txt)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageOnValidate') then
                        Library.PostPick();
                end;

                trigger OnDrillDown()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageOnDrillDown') then
                        Library.PostPick();
                end;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PostNow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageOnAction') then
                        Library.PostPick();
                end;
            }
        }
    }

    trigger OnInit()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnInit') then
            Library.PostPick();
    end;

    trigger OnOpenPage()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnOpenPage') then
            Library.PostPick();
    end;

    trigger OnAfterGetRecord()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnAfterGetRecord') then
            Library.PostPick();
    end;

    trigger OnModifyRecord(): Boolean
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnModifyRecord') then
            Library.PostPick();
    end;

    trigger OnClosePage()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageOnClosePage') then
            Library.PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

pageextension 84843 "CNP Call Page Ext" extends "CNP Call Page"
{
    actions
    {
        addlast(Processing)
        {
            action(PostFromExt)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('PageExtOnAction') then
                        Library.PostPick();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('PageExtOnOpenPage') then
            Library.PostPick();
    end;

    procedure PostPickFromExt()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

report 84843 "CNP Call Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Journal; "CNP Call Journal")
        {
            trigger OnAfterGetRecord()
            var
                Library: Codeunit "CNP Call Library";
                Switch: Codeunit "CNP Call Switch";
            begin
                if Switch.At('ReportOnAfterGetRecord') then
                    Library.PostPick();
            end;
        }
    }

    trigger OnPreReport()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('ReportOnPreReport') then
            Library.PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

reportextension 84843 "CNP Call Report Ext" extends "CNP Call Report"
{
    trigger OnPreReport()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('ReportExtOnPreReport') then
            Library.PostPick();
    end;

    procedure PostPickFromExt()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

xmlport 84843 "CNP Call XmlPort"
{
    Direction = Export;

    schema
    {
        textelement(root)
        {
            tableelement(Journal; "CNP Call Journal")
            {
                fieldelement(No; Journal."No.") { }

                trigger OnAfterGetRecord()
                var
                    Library: Codeunit "CNP Call Library";
                    Switch: Codeunit "CNP Call Switch";
                begin
                    if Switch.At('XmlPortOnAfterGetRecord') then
                        Library.PostPick();
                end;
            }
        }
    }

    trigger OnPreXmlPort()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('XmlPortOnPreXmlPort') then
            Library.PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

query 84843 "CNP Call Query"
{
    QueryType = Normal;

    elements
    {
        dataitem(Journal; "CNP Call Journal")
        {
            column(No; "No.") { }
        }
    }

    trigger OnBeforeOpen()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('QueryOnBeforeOpen') then
            Library.PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}

codeunit 84852 "CNP Call Publisher"
{
    procedure RaiseIntegration()
    begin
        OnIntegration();
    end;

    procedure RaiseBusiness()
    begin
        OnBusiness();
    end;

    procedure RaiseInternal()
    begin
        OnInternal();
    end;

    procedure RaiseIsolated()
    begin
        OnIsolated();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnIntegration()
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBusiness()
    begin
    end;

    [InternalEvent(false)]
    local procedure OnInternal()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated()
    begin
    end;
}

codeunit 84853 "CNP Call Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Call Publisher", 'OnIntegration', '', false, false)]
    local procedure HandleIntegration()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnIntegration') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Call Publisher", 'OnBusiness', '', false, false)]
    local procedure HandleBusiness()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnBusiness') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Call Publisher", 'OnInternal', '', false, false)]
    local procedure HandleInternal()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnInternal') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Call Publisher", 'OnIsolated', '', false, false)]
    local procedure HandleIsolated()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnIsolated') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure HandleAfterInsert(var Rec: Record "CNP Call Trigger"; RunTrigger: Boolean)
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnAfterInsertEvent') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Table, Database::"CNP Call Trigger", 'OnAfterValidateEvent', 'Txt', false, false)]
    local procedure HandleAfterValidate(var Rec: Record "CNP Call Trigger"; var xRec: Record "CNP Call Trigger"; CurrFieldNo: Integer)
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnAfterValidateEvent') then
            Library.PostPick();
    end;

    [EventSubscriber(ObjectType::Page, Page::"CNP Call Page", 'OnOpenPageEvent', '', false, false)]
    local procedure HandleOpenPage(var Rec: Record "CNP Call Journal")
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnOpenPageEvent') then
            Library.PostPick();
    end;
}

codeunit 84854 "CNP Call Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Call Publisher", 'OnIntegration', '', false, false)]
    local procedure HandleIntegration()
    var
        Library: Codeunit "CNP Call Library";
        Switch: Codeunit "CNP Call Switch";
    begin
        if Switch.At('OnIntegrationManual') then
            Library.PostPick();
    end;
}
