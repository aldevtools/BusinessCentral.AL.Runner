// Reads in the row code that no assumption covers: refused, as on main.
codeunit 50111 "DN Row Code Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "DN Lib";
        Mode: Codeunit "DN Mode";

    [Test]
    procedure DatabaseDelete_WebhookIsEmptyFiltered()
    begin
        Lib.DeleteDescending('filtered');
    end;

    [Test]
    procedure DatabaseDelete_WebhookCount()
    begin
        Lib.DeleteDescending('count');
    end;

    [Test]
    procedure DatabaseDelete_WebhookIsEmptyThroughRecordRef()
    begin
        Lib.DeleteDescending('recordref');
    end;

    [Test]
    procedure DatabaseDelete_OtherTableIsEmpty()
    begin
        Lib.DeleteDescending('other');
    end;

    [Test]
    procedure DatabaseDelete_WebhookThenOtherTableIsEmpty()
    begin
        Lib.DeleteDescending('then other');
    end;

    [Test]
    procedure OnDelete_WebhookIsEmpty()
    begin
        Lib.DeleteDescending('ondelete');
    end;

    [Test]
    procedure DatabaseDelete_WebhookHoldsARow()
    var
        Webhook: Record "API Webhook Subscription";
    begin
        Webhook."Subscription Id" := 'a';
        Webhook.Insert();
        Lib.DeleteDescending('webhook');
    end;
}
