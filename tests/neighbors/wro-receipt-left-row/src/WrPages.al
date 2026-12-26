page 50110 "WR Lines W"
{
    PageType = Worksheet;
    SourceTable = "WR Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VendorNoFld; VendorNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            group(More)
            {
                field(ItemNoFld; ItemNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(PlannedDateFld; PlannedDate)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Selected; LineSelected)
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        Log.Add('v:' + Rec.Tag);
                        if LineSelected then begin
                            TempSelected := Rec;
                            if TempSelected.Insert() then;
                        end else
                            if TempSelected.Get(Rec."Document No.", Rec."Line No.") then
                                TempSelected.Delete();
                    end;
                }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field("Planned Receipt Date"; Rec."Planned Receipt Date") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SelectAllAction)
            {
                ApplicationArea = All;
                Caption = 'Select All';

                trigger OnAction()
                begin
                    SelectAll();
                end;
            }
            action(SelectAllUpdAction)
            {
                ApplicationArea = All;
                Caption = 'Select All And Update';

                trigger OnAction()
                begin
                    SelectAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        CurrPage.Editable := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        LineSelected := TempSelected.Get(Rec."Document No.", Rec."Line No.");
    end;

    var
        TempSelected: Record "WR Line" temporary;
        Log: Codeunit "WR Log";
        VendorNo: Code[20];
        OrderNo: Code[20];
        ItemNo: Code[20];
        PlannedDate: Date;
        LineSelected: Boolean;
        VendorIsSet: Boolean;

    procedure SetVendorNo(NewVendorNo: Code[20])
    begin
        VendorNo := NewVendorNo;
        VendorIsSet := NewVendorNo <> '';
    end;

    procedure SetLinesToDisplay(var TempLine: Record "WR Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    procedure GetSelectedLines(var TempLine: Record "WR Line" temporary)
    begin
        TempLine.Copy(TempSelected, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "WR Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
                if not TempSelected.Get(TempLine."Document No.", TempLine."Line No.") then begin
                    TempSelected := TempLine;
                    TempSelected.Insert();
                end;
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure SetFilters()
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange(Rec."Document No.");
        Rec.SetRange(Rec."No.");
        Rec.SetRange(Rec."Planned Receipt Date");
        if not VendorIsSet then begin
            Rec.SetRange(Rec."Buy-from Vendor No.");
            if VendorNo <> '' then
                Rec.SetRange(Rec."Buy-from Vendor No.", VendorNo);
        end;
        if OrderNo <> '' then
            Rec.SetRange(Rec."Document No.", OrderNo);
        if ItemNo <> '' then
            Rec.SetRange(Rec."No.", ItemNo);
        if PlannedDate <> 0D then
            Rec.SetRange(Rec."Planned Receipt Date", 0D, PlannedDate);
        OnAfterSetFilter(Rec);
        CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterSetFilter(var Line: Record "WR Line")
    begin
    end;
}

page 50111 "WR Lines X"
{
    PageType = Worksheet;
    SourceTable = "WR Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VendorNoFld; VendorNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            group(More)
            {
                field(ItemNoFld; ItemNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(PlannedDateFld; PlannedDate)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Selected; LineSelected)
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        Log.Add('v:' + Rec.Tag);
                        if LineSelected then begin
                            TempSelected := Rec;
                            if TempSelected.Insert() then;
                        end else
                            if TempSelected.Get(Rec."Document No.", Rec."Line No.") then
                                TempSelected.Delete();
                    end;
                }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field("Planned Receipt Date"; Rec."Planned Receipt Date") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SelectAllAction)
            {
                ApplicationArea = All;
                Caption = 'Select All';

                trigger OnAction()
                begin
                    SelectAll();
                end;
            }
            action(SelectAllUpdAction)
            {
                ApplicationArea = All;
                Caption = 'Select All And Update';

                trigger OnAction()
                begin
                    SelectAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        CurrPage.Editable := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        LineSelected := TempSelected.Get(Rec."Document No.", Rec."Line No.");
    end;

    var
        TempSelected: Record "WR Line" temporary;
        Log: Codeunit "WR Log";
        VendorNo: Code[20];
        OrderNo: Code[20];
        ItemNo: Code[20];
        PlannedDate: Date;
        LineSelected: Boolean;
        VendorIsSet: Boolean;

    procedure SetVendorNo(NewVendorNo: Code[20])
    begin
        VendorNo := NewVendorNo;
        VendorIsSet := NewVendorNo <> '';
    end;

    procedure SetLinesToDisplay(var TempLine: Record "WR Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    procedure GetSelectedLines(var TempLine: Record "WR Line" temporary)
    begin
        TempLine.Copy(TempSelected, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "WR Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
                if not TempSelected.Get(TempLine."Document No.", TempLine."Line No.") then begin
                    TempSelected := TempLine;
                    TempSelected.Insert();
                end;
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure SetFilters()
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange(Rec."Document No.");
        Rec.SetRange(Rec."No.");
        Rec.SetRange(Rec."Planned Receipt Date");
        if not VendorIsSet then begin
            Rec.SetRange(Rec."Buy-from Vendor No.");
            if VendorNo <> '' then
                Rec.SetRange(Rec."Buy-from Vendor No.", VendorNo);
        end;
        if OrderNo <> '' then
            Rec.SetRange(Rec."Document No.", OrderNo);
        if ItemNo <> '' then
            Rec.SetRange(Rec."No.", ItemNo);
        if PlannedDate <> 0D then
            Rec.SetRange(Rec."Planned Receipt Date", 0D, PlannedDate);
        OnAfterSetFilter(Rec);
        CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterSetFilter(var Line: Record "WR Line")
    begin
    end;
}

pageextension 50120 "WR Lines X Ext" extends "WR Lines X"
{
    layout
    {
        addlast(More)
        {
            field(ContainerNoFld; ContainerNo)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    ExtLog.Add('{' + Rec.Tag);
                    if ContainerNo = '' then
                        Rec.SetRange("WR Container No.")
                    else
                        Rec.SetRange("WR Container No.", ContainerNo);
                    CurrPage.Update(false);
                    ExtLog.Add('}' + Rec.Tag);
                end;
            }
        }
        modify(ItemNoFld)
        {
            Visible = false;
            Enabled = false;
        }
    }

    var
        ExtLog: Codeunit "WR Log";
        ContainerNo: Code[20];
}

page 50112 "WR Lines C"
{
    PageType = Worksheet;
    SourceTable = "WR Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VendorNoFld; VendorNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            group(More)
            {
                field(ItemNoFld; ItemNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(PlannedDateFld; PlannedDate)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Selected; LineSelected)
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        Log.Add('v:' + Rec.Tag);
                        if LineSelected then begin
                            TempSelected := Rec;
                            if TempSelected.Insert() then;
                        end else
                            if TempSelected.Get(Rec."Document No.", Rec."Line No.") then
                                TempSelected.Delete();
                    end;
                }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field("Planned Receipt Date"; Rec."Planned Receipt Date") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SelectAllAction)
            {
                ApplicationArea = All;
                Caption = 'Select All';

                trigger OnAction()
                begin
                    SelectAll();
                end;
            }
            action(SelectAllUpdAction)
            {
                ApplicationArea = All;
                Caption = 'Select All And Update';

                trigger OnAction()
                begin
                    SelectAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        CurrPage.Editable := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        LineSelected := TempSelected.Get(Rec."Document No.", Rec."Line No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c:' + Rec.Tag);
    end;

    var
        TempSelected: Record "WR Line" temporary;
        Log: Codeunit "WR Log";
        VendorNo: Code[20];
        OrderNo: Code[20];
        ItemNo: Code[20];
        PlannedDate: Date;
        LineSelected: Boolean;
        VendorIsSet: Boolean;

    procedure SetVendorNo(NewVendorNo: Code[20])
    begin
        VendorNo := NewVendorNo;
        VendorIsSet := NewVendorNo <> '';
    end;

    procedure SetLinesToDisplay(var TempLine: Record "WR Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    procedure GetSelectedLines(var TempLine: Record "WR Line" temporary)
    begin
        TempLine.Copy(TempSelected, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "WR Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
                if not TempSelected.Get(TempLine."Document No.", TempLine."Line No.") then begin
                    TempSelected := TempLine;
                    TempSelected.Insert();
                end;
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure SetFilters()
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange(Rec."Document No.");
        Rec.SetRange(Rec."No.");
        Rec.SetRange(Rec."Planned Receipt Date");
        if not VendorIsSet then begin
            Rec.SetRange(Rec."Buy-from Vendor No.");
            if VendorNo <> '' then
                Rec.SetRange(Rec."Buy-from Vendor No.", VendorNo);
        end;
        if OrderNo <> '' then
            Rec.SetRange(Rec."Document No.", OrderNo);
        if ItemNo <> '' then
            Rec.SetRange(Rec."No.", ItemNo);
        if PlannedDate <> 0D then
            Rec.SetRange(Rec."Planned Receipt Date", 0D, PlannedDate);
        OnAfterSetFilter(Rec);
        CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterSetFilter(var Line: Record "WR Line")
    begin
    end;
}

page 50113 "WR Lines L"
{
    PageType = List;
    SourceTable = "WR Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VendorNoFld; VendorNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            group(More)
            {
                field(ItemNoFld; ItemNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(PlannedDateFld; PlannedDate)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Selected; LineSelected)
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        Log.Add('v:' + Rec.Tag);
                        if LineSelected then begin
                            TempSelected := Rec;
                            if TempSelected.Insert() then;
                        end else
                            if TempSelected.Get(Rec."Document No.", Rec."Line No.") then
                                TempSelected.Delete();
                    end;
                }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field("Planned Receipt Date"; Rec."Planned Receipt Date") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SelectAllAction)
            {
                ApplicationArea = All;
                Caption = 'Select All';

                trigger OnAction()
                begin
                    SelectAll();
                end;
            }
            action(SelectAllUpdAction)
            {
                ApplicationArea = All;
                Caption = 'Select All And Update';

                trigger OnAction()
                begin
                    SelectAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        CurrPage.Editable := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        LineSelected := TempSelected.Get(Rec."Document No.", Rec."Line No.");
    end;

    var
        TempSelected: Record "WR Line" temporary;
        Log: Codeunit "WR Log";
        VendorNo: Code[20];
        OrderNo: Code[20];
        ItemNo: Code[20];
        PlannedDate: Date;
        LineSelected: Boolean;
        VendorIsSet: Boolean;

    procedure SetVendorNo(NewVendorNo: Code[20])
    begin
        VendorNo := NewVendorNo;
        VendorIsSet := NewVendorNo <> '';
    end;

    procedure SetLinesToDisplay(var TempLine: Record "WR Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    procedure GetSelectedLines(var TempLine: Record "WR Line" temporary)
    begin
        TempLine.Copy(TempSelected, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "WR Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
                if not TempSelected.Get(TempLine."Document No.", TempLine."Line No.") then begin
                    TempSelected := TempLine;
                    TempSelected.Insert();
                end;
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure SetFilters()
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange(Rec."Document No.");
        Rec.SetRange(Rec."No.");
        Rec.SetRange(Rec."Planned Receipt Date");
        if not VendorIsSet then begin
            Rec.SetRange(Rec."Buy-from Vendor No.");
            if VendorNo <> '' then
                Rec.SetRange(Rec."Buy-from Vendor No.", VendorNo);
        end;
        if OrderNo <> '' then
            Rec.SetRange(Rec."Document No.", OrderNo);
        if ItemNo <> '' then
            Rec.SetRange(Rec."No.", ItemNo);
        if PlannedDate <> 0D then
            Rec.SetRange(Rec."Planned Receipt Date", 0D, PlannedDate);
        OnAfterSetFilter(Rec);
        CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterSetFilter(var Line: Record "WR Line")
    begin
    end;
}

page 50114 "WR Lines LX"
{
    PageType = List;
    SourceTable = "WR Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VendorNoFld; VendorNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            group(More)
            {
                field(ItemNoFld; ItemNo)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
                field(PlannedDateFld; PlannedDate)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        SetFilters();
                    end;
                }
            }
            repeater(Lines)
            {
                field(Selected; LineSelected)
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        Log.Add('v:' + Rec.Tag);
                        if LineSelected then begin
                            TempSelected := Rec;
                            if TempSelected.Insert() then;
                        end else
                            if TempSelected.Get(Rec."Document No.", Rec."Line No.") then
                                TempSelected.Delete();
                    end;
                }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field("Planned Receipt Date"; Rec."Planned Receipt Date") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SelectAllAction)
            {
                ApplicationArea = All;
                Caption = 'Select All';

                trigger OnAction()
                begin
                    SelectAll();
                end;
            }
            action(SelectAllUpdAction)
            {
                ApplicationArea = All;
                Caption = 'Select All And Update';

                trigger OnAction()
                begin
                    SelectAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('O');
        CurrPage.Editable := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        LineSelected := TempSelected.Get(Rec."Document No.", Rec."Line No.");
    end;

    var
        TempSelected: Record "WR Line" temporary;
        Log: Codeunit "WR Log";
        VendorNo: Code[20];
        OrderNo: Code[20];
        ItemNo: Code[20];
        PlannedDate: Date;
        LineSelected: Boolean;
        VendorIsSet: Boolean;

    procedure SetVendorNo(NewVendorNo: Code[20])
    begin
        VendorNo := NewVendorNo;
        VendorIsSet := NewVendorNo <> '';
    end;

    procedure SetLinesToDisplay(var TempLine: Record "WR Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    procedure GetSelectedLines(var TempLine: Record "WR Line" temporary)
    begin
        TempLine.Copy(TempSelected, true);
    end;

    local procedure SelectAll()
    var
        TempLine: Record "WR Line" temporary;
        Seen: Text;
    begin
        TempLine.Copy(Rec, true);
        if TempLine.FindSet() then
            repeat
                Seen += TempLine.Tag + ',';
                if not TempSelected.Get(TempLine."Document No.", TempLine."Line No.") then begin
                    TempSelected := TempLine;
                    TempSelected.Insert();
                end;
            until TempLine.Next() = 0;
        Log.Add('S(' + Seen + ')');
    end;

    local procedure SetFilters()
    begin
        Log.Add('[' + Rec.Tag);
        Rec.SetRange(Rec."Document No.");
        Rec.SetRange(Rec."No.");
        Rec.SetRange(Rec."Planned Receipt Date");
        if not VendorIsSet then begin
            Rec.SetRange(Rec."Buy-from Vendor No.");
            if VendorNo <> '' then
                Rec.SetRange(Rec."Buy-from Vendor No.", VendorNo);
        end;
        if OrderNo <> '' then
            Rec.SetRange(Rec."Document No.", OrderNo);
        if ItemNo <> '' then
            Rec.SetRange(Rec."No.", ItemNo);
        if PlannedDate <> 0D then
            Rec.SetRange(Rec."Planned Receipt Date", 0D, PlannedDate);
        OnAfterSetFilter(Rec);
        CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterSetFilter(var Line: Record "WR Line")
    begin
    end;
}

pageextension 50121 "WR Lines LX Ext" extends "WR Lines LX"
{
    layout
    {
        addlast(More)
        {
            field(ContainerNoFld; ContainerNo)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    ExtLog.Add('{' + Rec.Tag);
                    if ContainerNo = '' then
                        Rec.SetRange("WR Container No.")
                    else
                        Rec.SetRange("WR Container No.", ContainerNo);
                    CurrPage.Update(false);
                    ExtLog.Add('}' + Rec.Tag);
                end;
            }
        }
        modify(ItemNoFld)
        {
            Visible = false;
            Enabled = false;
        }
    }

    var
        ExtLog: Codeunit "WR Log";
        ContainerNo: Code[20];
}
