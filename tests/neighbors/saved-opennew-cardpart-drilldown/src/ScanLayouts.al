// Isolated pages vary one fact of the saved OpenNew fixture at a time.
page 59109 "Scan Host 59109"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        Reads += 1;
    end;
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        Reads: Integer;
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59109 "Scan Layout 59109" extends "Scan Host 59109"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59110 "Scan Host 59110"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59110 "Scan Layout 59110" extends "Scan Host 59110"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59111 "Scan Host 59111"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59111 "Scan Layout 59111" extends "Scan Host 59111"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59112 "Scan Host 59112"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(ExtraLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59112 "Scan Layout 59112" extends "Scan Host 59112"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59113 "Scan Host 59113"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        CurrentDescription := 'LOCAL';
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59113 "Scan Layout 59113" extends "Scan Host 59113"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59114 "Scan Host 59114"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
    end;
}

pageextension 59114 "Scan Layout 59114" extends "Scan Host 59114"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59115 "Scan Host 59115"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        if ScanText = 'ORDER-1' then
                            Error('First scan rejected.');
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59115 "Scan Layout 59115" extends "Scan Host 59115"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59116 "Scan Host 59116"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text[50];
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59116 "Scan Layout 59116" extends "Scan Host 59116"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59117 "Scan Host 59117"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Code[20];
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59117 "Scan Layout 59117" extends "Scan Host 59117"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59118 "Scan Host 59118"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText) { ApplicationArea = All; }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59118 "Scan Layout 59118" extends "Scan Host 59118"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59119 "Scan Host 59119"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    Editable = false;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59119 "Scan Layout 59119" extends "Scan Host 59119"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59120 "Scan Host 59120"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    Enabled = false;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59120 "Scan Layout 59120" extends "Scan Host 59120"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59121 "Scan Host 59121"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    Visible = false;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59121 "Scan Layout 59121" extends "Scan Host 59121"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59122 "Scan Host 59122"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59122 "Scan Layout 59122" extends "Scan Host 59122"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
            field(Extra; Rec.Description) { ApplicationArea = All; }
        }
    }
}

page 59123 "Scan Host 59123"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59123 "Scan Layout 59123" extends "Scan Host 59123"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
            part(Extra; "PAG ON Refresh Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
        }
    }
}

page 59124 "Scan Host 59124"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59124 "Scan Layout 59124" extends "Scan Host 59124"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package")
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Rec.Description := 'VALIDATED';
                end;
            }
        }
    }
}

page 59125 "Scan Host 59125"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "PAG ON Refresh Actions")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59125 "Scan Layout 59125" extends "Scan Host 59125"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
    actions
    {
        addlast(Processing)
        {
            action(Extra)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.TestField(Description, 'READY');
                end;
            }
        }
    }
}

table 59126 "Scan Header 59126"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[50]) { }
        field(3; "Package Code"; Code[20]) { }
        field(4; "Scanned Package"; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert()
    begin
        if "No." = '' then
            "No." := 'AUTO';
        "Package Code" := 'FIRST';
    end;
    trigger OnModify()
    begin
        Description := 'MODIFIED';
    end;
}

codeunit 59126 "Scan Worker 59126"
{
    procedure ApplyScan(var Header: Record "Scan Header 59126")
    begin
        Header."Scanned Package" := Header."Package Code";
        Header.Modify();
    end;
}

page 59326 "Scan Cue 59126"
{
    PageType = CardPart;
    SourceTable = "Scan Header 59126";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;
                    trigger OnDrillDown()
                    var
                        Header: Record "Scan Header 59126";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header."Package Code" := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }
    var
        Count: Integer;
}

page 59126 "Scan Host 59126"
{
    PageType = Document;
    SourceTable = "Scan Header 59126";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "Scan Cue 59126")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "Scan Worker 59126";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59126 "Scan Layout 59126" extends "Scan Host 59126"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

table 59127 "Scan Header 59127"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[50]) { }
        field(3; "Package Code"; Code[20]) { }
        field(4; "Scanned Package"; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert()
    begin
        if "No." = '' then
            "No." := 'AUTO';
        "Package Code" := 'FIRST';
    end;
}

codeunit 59127 "Scan Worker 59127"
{
    procedure ApplyScan(var Header: Record "Scan Header 59127")
    begin
        Header."Scanned Package" := Header."Package Code";
        Header.Modify();
    end;
}

codeunit 59427 "Scan Subscriber 59127"
{
    [EventSubscriber(ObjectType::Table, Database::"Scan Header 59127", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "Scan Header 59127"; var xRec: Record "Scan Header 59127"; RunTrigger: Boolean)
    begin
        Seen := true;
    end;
    var
        Seen: Boolean;
}

page 59327 "Scan Cue 59127"
{
    PageType = CardPart;
    SourceTable = "Scan Header 59127";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;
                    trigger OnDrillDown()
                    var
                        Header: Record "Scan Header 59127";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header."Package Code" := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }
    var
        Count: Integer;
}

page 59127 "Scan Host 59127"
{
    PageType = Document;
    SourceTable = "Scan Header 59127";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "Scan Cue 59127")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "Scan Worker 59127";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59127 "Scan Layout 59127" extends "Scan Host 59127"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59328 "Scan Cue 59128"
{
    PageType = CardPart;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;
                    trigger OnDrillDown()
                    var
                        Header: Record "PAG ON Refresh Header";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header."Package Code" := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }
    var
        Count: Integer;
}

pageextension 59328 "Scan Cue Layout 59128" extends "Scan Cue 59128"
{
    layout
    {
        addlast(Commands)
        {
            field(Extra; Rec.Description) { ApplicationArea = All; }
        }
    }
}

page 59128 "Scan Host 59128"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "Scan Cue 59128")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59128 "Scan Layout 59128" extends "Scan Host 59128"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

page 59329 "Scan Cue 59129"
{
    PageType = CardPart;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;
                    trigger OnDrillDown()
                    var
                        Header: Record "PAG ON Refresh Header";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header.Description := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }
    var
        Count: Integer;
}

page 59129 "Scan Host 59129"
{
    PageType = Document;
    SourceTable = "PAG ON Refresh Header";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "Scan Cue 59129")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "PAG ON Refresh Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "PAG ON Refresh Worker";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59129 "Scan Layout 59129" extends "Scan Host 59129"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}

table 59130 "Scan Header 59130"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Description; Text[50]) { }
        field(3; "Package Code"; Code[20]) { }
        field(4; "Scanned Package"; Code[20]) { }
    }
    keys { key(PK; "No.") { } }
    trigger OnInsert()
    begin
        if "No." = 0 then
            "No." := 1;
        "Package Code" := 'FIRST';
    end;
}

codeunit 59130 "Scan Worker 59130"
{
    procedure ApplyScan(var Header: Record "Scan Header 59130")
    begin
        Header."Scanned Package" := Header."Package Code";
        Header.Modify();
    end;
}

table 59230 "Scan Line 59130"
{
    fields { field(1; "Header No."; Integer) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { } }
}

page 59230 "Scan Lines 59130"
{
    PageType = ListPart;
    SourceTable = "Scan Line 59130";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
}

page 59330 "Scan Cue 59130"
{
    PageType = CardPart;
    SourceTable = "Scan Header 59130";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            cuegroup(Commands)
            {
                field(NewPackage; Count)
                {
                    ApplicationArea = All;
                    trigger OnDrillDown()
                    var
                        Header: Record "Scan Header 59130";
                    begin
                        Rec.FilterGroup(4);
                        Header.Get(Rec.GetRangeMax("No."));
                        Rec.FilterGroup(0);
                        Header."Package Code" := 'SECOND';
                        Header.Modify(true);
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }
    var
        Count: Integer;
}

page 59130 "Scan Host 59130"
{
    PageType = Document;
    SourceTable = "Scan Header 59130";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PackageCode; Rec."Package Code") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(Scan; ScanText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        ValidateScan();
                        CurrPage.Update(false);
                    end;
                }
            }
            part(FirstLines; "Scan Lines 59130")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
            part(PackageActions; "Scan Cue 59130")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
                UpdatePropagation = Both;
            }
            part(SecondLines; "Scan Lines 59130")
            {
                ApplicationArea = All;
                SubPageLink = "Header No." = field("No.");
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        CurrentDescription := Rec.Description;
    end;
    var
        ScanText: Text;
        CurrentDescription: Text[50];
    local procedure ValidateScan()
    var
        Worker: Codeunit "Scan Worker 59130";
    begin
        Worker.ApplyScan(Rec);
        ScanText := '';
        CurrPage.Update(false);
    end;
}

pageextension 59130 "Scan Layout 59130" extends "Scan Host 59130"
{
    layout
    {
        addlast(General)
        {
            field(ScannedPackage; Rec."Scanned Package") { ApplicationArea = All; }
        }
    }
}
