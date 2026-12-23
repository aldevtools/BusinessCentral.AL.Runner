tableextension 50200 "LT11286N Other Ext" extends "LT11286N Row"
{
    fields
    {
        field(50200; XPlain; Decimal) { Caption = 'XPlain cap'; }
        modify(TwoMod) { Caption = 'TwoMod modcap two'; }
        modify(OneMod) { Caption = 'OneMod modcap'; }
    }

    var
        OtherGlobalLbl: Label 'Other global';

    procedure OtherLabel(): Text
    var
        OtherLbl: Label 'Other local';
    begin
        exit(OtherLbl + '|' + OtherGlobalLbl);
    end;
}

pageextension 50200 "LT11286N Card Ext" extends "LT11286N Card Two"
{
    procedure PageExtLabel(): Text
    var
        PageExtLbl: Label 'Page ext label';
    begin
        exit(PageExtLbl);
    end;

    trigger OnOpenPage()
    begin
        Message(PageExtLabel());
    end;
}

reportextension 50200 "LT11286N Rep Ext" extends "LT11286N Rep"
{
    var
        RepExtLbl: Label 'Report ext label';

    trigger OnPreReport()
    begin
        Message(RepExtLbl);
    end;
}
