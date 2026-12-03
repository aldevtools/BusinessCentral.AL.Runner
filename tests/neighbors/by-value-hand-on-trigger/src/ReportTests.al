codeunit 50111 "NB BHT Report Tests"
{
    // The report rows (group B) in a codeunit of their own: a refusal in "NB BHT Tests" no longer stops them (review of
    // PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure RunSender(Cell: Text; Direct: Boolean)
    var
        V: Record "NB BHT Value";
        Rep: Report "NB BHT Sender";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        if Direct then
            Rep.Run()
        else
            Rep.RunModal();
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure B01_Sender_RunModal_Handler()
    begin
        Setup('plain', false);
        RunSender('B01_Sender_RunModal_Handler', false);
    end;

    [Test]
    procedure B02_Sender_Run_Plain()
    begin
        Setup('plain', false);
        RunSender('B02_Sender_Run_Plain', true);
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := Answer;
    end;
}
