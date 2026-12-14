// Neighbors of runner_rollback.rs `draws_kept` (assumption runner-function-range-commit, corpus PR 2242
// SeqRangeCommitFunction.al): what later tests read from a number sequence after a test's Range, or its Nexts after a Commit().
// Every sequence is made by the install codeunit. "RCF" names are of every company (CompanySpecific false), "RCC" names of the
// company. Test A_Draws draws; every later test reads Current and, in the served shapes, takes one Next.
codeunit 55600 "RC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'RCF Range First|RCF Commit Range|RCF Range Commit Range|RCF Try Range|RCF Commit Next|RCF Two Commits Next|RCF Commits Around|RCF Try Range Commit|RCF Range Guarded Second|RCF None Unguarded Run|RCF Commit Next Guarded|RCF Commit Range Guarded|RCF Commit Range Guarded Second|RCF Commit Event Next|RCF Failed Run Commit|RCF Range Guarded Import|RCF Range Page|RCF None Next Page|RCF None Page Range|RCF Update Report Commit|RCF None Three Reports|RCF Next Unguarded Second|RCF Range Unguarded Second|RCF Update Report Import|RCF None Page Twice|RCF Every Unguarded Range|RCF Every Event Range|RCF Every Next Range|RCF Import Range|RCF Report Range|RCF Range Guarded Range|RCF Range Third Test|RCF Next Report Import Second'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1, false);
            if NumberSequence.Next(Name, false) = 0 then;
        end;
        foreach Name in 'RCC Range First Company|RCC Range Second Test|RCC Commit Range Second|RCC Range Commit|RCC Commit Range Commit|RCC Range Range|RCC Range Next|RCC Commit Next Company|RCC Commit Next Second|RCC Next Commit Next|RCC Five Commits|RCC Next Commit|RCC Commit Try Range Second|RCC Range Guarded Run|RCC Guarded Run Range|RCC Range Isolated Event|RCC None Run Range|RCC Range Chain|RCC Guarded Run Range Second|RCC Commit Guarded Range|RCC Range Subscriber Commit|RCC None Report Run|RCC Commit Guarded Next|RCC Commit Next Run Second|RCC Range Failed|RCC Commit Next Failed|RCC Range Restart|RCC Range Delete Insert|RCC OnRun Next|RCC OnRun Commit|RCC OnRun Guarded Run|RCC Range Report Run|RCC Range Update Report|RCC None Range Page|RCC Page Range|RCC Update Report Range|RCC Update Report Second|RCC Range Range Update|RCC Unguarded Run Range|RCC Unguarded Range Second|RCC Commit Next Unguarded|RCC None Two Reports|RCC Two Imports|RCC OnRun Unguarded Run|RCC Range Unguarded Run|RCC Next Range|RCC Isolated Event Range|RCC Range Two Pages|RCC Range Page Second|RCC OnRun Page|RCC Range Two Quiet Reports|RCC Range Report Second|RCC Report Range Second|RCC Range Import Export|RCC Range Import Second|RCC Range Export Second|RCC None Range Import|RCC Range Commit Report|RCC Range Range Report|RCC Range Page Run|RCC Next Range Second|RCC Range Next Commit|RCC Range Two Guarded Runs|RCC Range Guarded Third|RCC Range Guarded Commit Second|RCC Range Two Unguarded Runs|RCC Range Commit Unguarded|RCC Range Range Guarded|RCC Commit Next Chain|RCC Range Commit Chain|RCC Range Import|RCC Range Export|RCC Range Guarded Commit|RCC Next Two Pages Second'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}

codeunit 55601 "RC Calls"
{
    var
        Bases: Dictionary of [Text, BigInteger];

    procedure Note(Name: Text)
    begin
        Bases.Set(Name, Read(Name));
    end;

    procedure Read(Name: Text): BigInteger
    begin
        if Every(Name) then
            exit(NumberSequence.Current(Name, false));
        exit(NumberSequence.Current(Name));
    end;

    procedure TakeNext(Name: Text)
    begin
        if Every(Name) then begin
            if NumberSequence.Next(Name, false) = 0 then;
        end else
            if NumberSequence.Next(Name) = 0 then;
    end;

    procedure TakeRange(Name: Text)
    begin
        if Every(Name) then begin
            if NumberSequence.Range(Name, 3, false) = 0 then;
        end else
            if NumberSequence.Range(Name, 3) = 0 then;
    end;

    [TryFunction]
    procedure TryRange(Name: Text)
    begin
        TakeRange(Name);
    end;

    procedure Expect(Name: Text; Expected: BigInteger)
    begin
        if Read(Name) <> Bases.Get(Name) + Expected then
            Error('%1: expected Base+%2, got Base+%3', Name, Expected, Read(Name) - Bases.Get(Name));
    end;

    procedure ExpectThenNext(Name: Text; Expected: BigInteger)
    begin
        Expect(Name, Expected);
        TakeNext(Name);
    end;

    procedure RaiseQuiet()
    begin
        OnQuiet();
    end;

    procedure RaiseCommit()
    begin
        OnCommitting();
    end;

    procedure ImportGuarded()
    var
        Document: Record "RC Document" temporary;
        OutStr: OutStream;
        InStr: InStream;
    begin
        Document.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<Root><Item/></Root>');
        Document.Data.CreateInStream(InStr);
        if not Xmlport.Import(Xmlport::"RC Quiet XmlPort", InStr) then Error('import failed');
    end;

    procedure Import()
    var
        Document: Record "RC Document" temporary;
        OutStr: OutStream;
        InStr: InStream;
    begin
        Document.Data.CreateOutStream(OutStr);
        OutStr.WriteText('<Root><Item/></Root>');
        Document.Data.CreateInStream(InStr);
        Xmlport.Import(Xmlport::"RC Quiet XmlPort", InStr);
    end;

    procedure Export()
    var
        Document: Record "RC Document" temporary;
        OutStr: OutStream;
    begin
        Document.Data.CreateOutStream(OutStr);
        Xmlport.Export(Xmlport::"RC Quiet XmlPort", OutStr);
    end;

    procedure OpenAndClosePage()
    var
        QuietPage: TestPage "RC Quiet Page";
    begin
        QuietPage.OpenView();
        QuietPage.Close();
    end;

    local procedure Every(Name: Text): Boolean
    begin
        exit(Name.StartsWith('RCF'));
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnQuiet()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnCommitting()
    begin
    end;
}

codeunit 55602 "RC Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RC Calls", 'OnQuiet', '', false, false)]
    local procedure Quiet()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RC Calls", 'OnCommitting', '', false, false)]
    local procedure Committing()
    begin
        Commit();
    end;
}

codeunit 55603 "RC Quiet Run"
{
    trigger OnRun()
    begin
    end;
}

codeunit 55604 "RC Failing Run"
{
    trigger OnRun()
    var
        Calls: Codeunit "RC Calls";
    begin
        Calls.TakeRange('RCF Failed Run Commit');
        Commit();
        Error('RC expected');
    end;
}

report 55605 "RC Quiet Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

report 55606 "RC Update Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    TransactionType = Update;
}

page 55607 "RC Quiet Page"
{
    PageType = Card;
    ApplicationArea = All;
    Editable = false;
}

xmlport 55608 "RC Quiet XmlPort"
{
    Direction = Both;
    Format = Xml;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            textelement(Item)
            {
            }
        }
    }
}

table 55609 "RC Document"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20])
        {
        }
        field(2; Data; Blob)
        {
        }
    }

    keys
    {
        key(PK; "Code")
        {
            Clustered = true;
        }
    }
}
