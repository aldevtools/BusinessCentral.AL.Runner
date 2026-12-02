// Review round 1 of the xRec chains (al-runner issue 6924): XApp A on Base Application's Sales Line and Customer, as in corpus PR
// 1837 (WxcXaObjects.al), with one mode per neighbor shape. Every trigger and procedure does nothing while the mode is empty.
codeunit 54930 "NWR Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        CurMode: Text;

    procedure Reset()
    begin
        Clear(Lines);
        CurMode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;
}

codeunit 54931 "NWR SL Reader"
{
    procedure ReadSalesLine(xSalesLine: Record "Sales Line")
    var
        Log: Codeunit "NWR Log";
    begin
        Log.Add('C x=' + Format(xSalesLine.Quantity) + '|' + xSalesLine."Description 2");
    end;

    procedure ReadAndChangeSalesLine(xSalesLine: Record "Sales Line")
    var
        Log: Codeunit "NWR Log";
    begin
        xSalesLine."Description 2" := 'CU';
        xSalesLine.Quantity := 99;
        Log.Add('C2 x=' + Format(xSalesLine.Quantity) + '|' + xSalesLine."Description 2");
    end;
}

tableextension 54932 "NWR SL Ext" extends "Sales Line"
{
    fields
    {
        field(54930; "NWR Note"; Text[30]) { }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NWR Log";
    begin
        if Log.Mode() = 'pubvarchg' then
            ChainPublicNwr()
        else
            ChainNwr();
    end;

    trigger OnDelete()
    begin
        ChainNwr();
    end;

    local procedure ChainNwr()
    var
        Log: Codeunit "NWR Log";
    begin
        if Log.Mode() = '' then
            exit;
        HandleSalesLineNwr(xRec);
        Log.Add('T2 x=' + Format(xRec.Quantity) + '|' + xRec."Description 2" + '|' + xRec.Description + '|' + xRec."NWR Note");
    end;

    // Neighbor A_Insert_PublicFirstProcedure: the first procedure is not local (the cells' ChainWxc is, WxcXaObjects.al:90).
    procedure ChainPublicNwr()
    var
        Log: Codeunit "NWR Log";
    begin
        HandleSalesLineNwr(xRec);
        Log.Add('T2 x=' + Format(xRec.Quantity) + '|' + xRec."Description 2");
    end;

    procedure HandleSalesLineNwr(var xSalesLine: Record "Sales Line")
    var
        Reader: Codeunit "NWR SL Reader";
        Other: Codeunit "NWR B Reader";
        Log: Codeunit "NWR Log";
    begin
        case Log.Mode() of
            'cuchg':
                Reader.ReadAndChangeSalesLine(xSalesLine);
            'cuother':
                Log.Add('B ' + Other.ReadAndChangeSalesLine(xSalesLine));
            'varchg', 'pubvarchg':
                begin
                    xSalesLine."Description 2" := 'P';
                    xSalesLine.Quantity := 98;
                end;
            'vardesc':
                xSalesLine.Description := 'PD';
            'varflow':
                xSalesLine."Reserved Quantity" := 3;
            'varext':
                xSalesLine."NWR Note" := 'PN';
        end;
        Reader.ReadSalesLine(xSalesLine);
    end;
}

codeunit 54933 "NWR Cust Reg"
{
    procedure ValidateRegistrationNo(var Customer: Record Customer; var xCustomer: Record Customer)
    var
        Log: Codeunit "NWR Log";
    begin
        Log.Add('C r=' + Customer."VAT Registration No." + ' x=' + xCustomer."VAT Registration No." + '|' + xCustomer.Name);
    end;

    procedure AssignAndRead(var Customer: Record Customer; var xCustomer: Record Customer)
    var
        Log: Codeunit "NWR Log";
    begin
        xCustomer.Name := 'W';
        Log.Add('C x=' + xCustomer."VAT Registration No." + '|' + xCustomer.Name);
    end;
}

tableextension 54934 "NWR Cust Ext" extends Customer
{
    procedure ValidateRegistrationNoNwr()
    var
        Reg: Codeunit "NWR Cust Reg";
    begin
        Reg.ValidateRegistrationNo(Rec, xRec);
    end;

    // Neighbor B_ProcAssignsXRec: the extension procedure writes xRec (every chain B cell only reads).
    procedure AssignXRecNwr()
    var
        Reg: Codeunit "NWR Cust Reg";
    begin
        xRec.Name := 'W';
        Reg.ValidateRegistrationNo(Rec, xRec);
    end;

    // Neighbor B_CodeunitAssignsXRec: the codeunit writes the xRec it gets by var.
    procedure CodeunitAssignsNwr()
    var
        Reg: Codeunit "NWR Cust Reg";
    begin
        Reg.AssignAndRead(Rec, xRec);
    end;

    // Neighbor B_ExtAndCodeunitInDifferentApps: the codeunit is in XApp B.
    procedure OtherAppNwr()
    var
        Other: Codeunit "NWR B Reader";
        Log: Codeunit "NWR Log";
    begin
        Log.Add(Other.ReadCustomer(Rec, xRec));
    end;
}
