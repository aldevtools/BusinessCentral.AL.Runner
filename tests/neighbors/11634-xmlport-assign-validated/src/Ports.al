// The ports of the neighbor shapes. The log records each trigger in the order it ran.
xmlport 50110 "NB Elem"
{
    // Elements with the trigger, then one without.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Num; Row.Num) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Num', Format(Row.Num, 0, 9)); case Log.ModeOf('Num') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50111 "NB Attr"
{
    // Attributes with the trigger, then elements.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldattribute(Id; Row.Id) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldattribute(Txt; Row.Txt) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldattribute(Num; Row.Num) { Occurrence = Optional; trigger OnAfterAssignField() begin Log.Assigned('Num', Format(Row.Num, 0, 9)); case Log.ModeOf('Num') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50112 "NB Attr Plain"
{
    // Attributes without a trigger.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldattribute(Id; Row.Id) { Occurrence = Optional;  }
                fieldattribute(Txt; Row.Txt) { Occurrence = Optional;  }
                fieldattribute(Rel; Row.Rel) { Occurrence = Optional;  }
                fieldattribute(Tim; Row.Tim) { Occurrence = Optional;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50113 "NB Temp Plain"
{
    // A temporary table element, no trigger.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                UseTemporary = true;
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero;  }
                fieldelement(Num; Row.Num) { MinOccurs = Zero;  }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Format(Row.Id) + ' ' + Row.Txt + ' ' + Row.Own); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50114 "NB VarText"
{
    // Format = VariableText.
    Format = VariableText;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50115 "NB FixText"
{
    // Format = FixedText.
    Format = FixedText;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { Width = 2; trigger OnAfterAssignField() begin Log.Assigned('Id', Format(Row.Id, 0, 9)); case Log.ModeOf('Id') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Txt; Row.Txt) { Width = 5; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50116 "NB Wrapped"
{
    // The field element stands in a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                textelement(Wrap) { fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; } }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50117 "NB Legacy"
{
    // FormatEvaluate = Legacy, a blank Time.
    Format = Xml; FormatEvaluate = Legacy;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Tim; Row.Tim) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50118 "NB RecordId"
{
    // A RecordId field with OnValidate, a type that is not measured.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Bin; Row.Bin) { trigger OnAfterAssignField() begin Log.Add('A.Bin'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50119 "NB Ext Trigger"
{
    // The field has validate triggers of a table extension.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Base Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50120 "NB Ext Relation"
{
    // The field has a TableRelation of a table extension.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Base Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Rel; Row.Rel) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Rel', Format(Row.Rel, 0, 9)); case Log.ModeOf('Rel') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50121 "NB Rec Temp"
{
    // A table element without UseTemporary that gets a temporary record.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Format(Row.Id) + ' ' + Row.Txt + ' ' + Row.Own); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50122 "NB Outer Field"
{
    // A field element of the outer record inside the nested table element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                tableelement(Inner; "NB Rel")
                {
                    MinOccurs = Zero;
                    fieldelement(Code; Inner.Code) { }
                    fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50123 "NB Nested After"
{
    // A nested table element after the fields.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                tableelement(Inner; "NB Rel")
                {
                    MinOccurs = Zero;
                    fieldelement(Code; Inner.Code) { }
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50124 "NB Text Break"
{
    // Break in OnAfterAssignVariable of a text element, not in a field node.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                textelement(Head) { trigger OnAfterAssignVariable() begin Log.Add('A.Head'); currXMLport.Break(); end; }
                fieldelement(Txt; Row.Txt) { MinOccurs = Zero; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50125 "NB No Validate"
{
    // FieldValidate = No, the trigger asks for Break before the last field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                
                fieldelement(Id; Row.Id) { MinOccurs = Zero;  }
                fieldelement(Txt; Row.Txt) { FieldValidate = No; trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); case Log.ModeOf('Txt') of 1: currXMLport.Skip(); 2: currXMLport.Break(); end; end; }
                fieldelement(Num; Row.Num) { MinOccurs = Zero;  }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50126 "NB Issue Attr"
{
    // An attribute with the trigger into a field without validation.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Row.Own); end; }
                fieldelement(Id; Row.Id) { }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50127 "NB Issue Elem"
{
    // An element with the trigger into a field without validation.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Row.Own); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50128 "NB Issue Temp"
{
    // FieldValidate = Yes on a temporary table element, no trigger on the node.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                UseTemporary = true;
                fieldattribute(Id; Row.Id) { }
                fieldattribute(Rel; Row.Rel) { FieldValidate = Yes; }
                trigger OnAfterInsertRecord() begin Log.Add('row ' + Row.Rel); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50129 "NB VarText Time"
{
    // A Time column without validation, FormatEvaluate = Xml.
    Format = VariableText; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Pln; Row.Pln) { }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50130 "NB FixText Time"
{
    // A Time column without validation, FormatEvaluate = Xml.
    Format = FixedText; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { Width = 2; }
                fieldelement(Pln; Row.Pln) { Width = 8; }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50131 "NB Wrapped Time"
{
    // The Time element stands in a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Wrap) { fieldelement(Pln; Row.Pln) { } }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50132 "NB Keep Space"
{
    // A Time element with PreserveWhiteSpace.
    Format = Xml; FormatEvaluate = Xml; PreserveWhiteSpace = true;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Pln; Row.Pln) { }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50133 "NB Time Unit"
{
    // A Time element with an attribute below it.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Pln; Row.Pln) { textattribute(Unit) { } }
                trigger OnBeforeInsertRecord() begin Log.Add('Pln ' + Format(Row.Pln, 0, 9)); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50134 "NB Text Asks"
{
    // Break asked by a text element, then a field with a trigger and one more.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                textelement(Head) { trigger OnAfterAssignVariable() begin currXMLport.Break(); end; }
                fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Format(Row.Own, 0, 9)); end; }
                fieldelement(Cnt; Row.Cnt) { }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50135 "NB Plain Number"
{
    // An attribute with the trigger into an Integer field without validation.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Cnt; Row.Cnt) { trigger OnAfterAssignField() begin Log.Assigned('Cnt', Format(Row.Cnt, 0, 9)); end; }
                fieldelement(Id; Row.Id) { }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50136 "NB Break Unit"
{
    // Break in a field element with an attribute below it.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Own; Row.Own) { textattribute(Unit) { trigger OnAfterAssignVariable() begin Log.Add('A.Unit'); end; } trigger OnAfterAssignField() begin Log.Assigned('Own', Format(Row.Own, 0, 9)); currXMLport.Break(); end; }
                fieldelement(Cnt; Row.Cnt) { trigger OnAfterAssignField() begin Log.Assigned('Cnt', Format(Row.Cnt, 0, 9)); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50137 "NB Break Tail"
{
    // Break in a field element, then a text element only.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Format(Row.Own, 0, 9)); currXMLport.Break(); end; }
                textelement(Tail) { trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50138 "NB Update"
{
    // AutoUpdate, a validated field with the trigger.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                AutoUpdate = true;
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50139 "NB Init Skip"
{
    // Skip in OnAfterInitRecord, a field trigger, then a validated field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Format(Row.Own, 0, 9)); end; }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); end; }
                trigger OnAfterInitRecord() begin currXMLport.Skip(); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50140 "NB Checked Unit"
{
    // A validated field element with an attribute below it.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { textattribute(Unit) { } trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50141 "NB Checked Tail"
{
    // Break in a validated field element, then a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                textelement(Tail) { trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50142 "NB Checked Wrap"
{
    // Break in a validated field element, then a text element around a field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                textelement(Wrap) { fieldelement(Cnt; Row.Cnt) { } }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50143 "NB Checked Wrap Table"
{
    // Break in a validated field element, then a text element around a table element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                textelement(Wrap) { tableelement(Inner; "NB Rel") { MinOccurs = Zero; fieldelement(Code; Inner.Code) { } } }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50144 "NB Checked Text Attr"
{
    // Break in a validated field attribute, then a text attribute.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Id; Row.Id) { }
                fieldattribute(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                textattribute(Tail) { trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50145 "NB Skip Used"
{
    // Skip in OnAfterInitRecord, used by the save before the linked rows, then a validated field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                tableelement(Inner; "NB Rel")
                {
                    LinkTable = Row; LinkFields = Code = field(Rel);
                    MinOccurs = Zero;
                    textelement(Note) { MinOccurs = Zero; }
                }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); end; }
                trigger OnAfterInitRecord() begin currXMLport.Skip(); end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50146 "NB Text Skip Used"
{
    // Skip in a text element, used by the save before the linked rows, then a validated field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                textelement(Head) { trigger OnAfterAssignVariable() begin currXMLport.Skip(); end; }
                tableelement(Inner; "NB Rel")
                {
                    LinkTable = Row; LinkFields = Code = field(Rel);
                    MinOccurs = Zero;
                    textelement(Note) { MinOccurs = Zero; }
                }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50147 "NB Outer Break"
{
    // Break in a field element of the outer record inside the nested table element, then another field.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                tableelement(Inner; "NB Rel")
                {
                    MinOccurs = Zero;
                    fieldelement(Code; Inner.Code) { }
                    fieldelement(Own; Row.Own) { trigger OnAfterAssignField() begin Log.Assigned('Own', Format(Row.Own, 0, 9)); currXMLport.Break(); end; }
                    fieldelement(Cnt; Row.Cnt) { }
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50148 "NB Checked Attr Tail"
{
    // Break in a validated field attribute, then a text element.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Id; Row.Id) { }
                fieldattribute(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                textelement(Tail) { trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50149 "NB Last Break Foot"
{
    // Break in the last node of a row, then a text attribute outside every row.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
            }
            textelement(Foot)
            {
                textattribute(Note) { trigger OnAfterAssignVariable() begin Log.Add('A.Note'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50150 "NB Nested Last Break"
{
    // Break in the last node of a nested row, then a text element of the next nested row or of the outer row.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Outer; "NB Rel")
            {
                fieldelement(Code; Outer.Code) { }
                tableelement(Row; "NB Row")
                {
                    textelement(Head) { trigger OnAfterAssignVariable() begin Log.Add('A.Head'); end; }
                    fieldelement(Id; Row.Id) { }
                    fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                }
                textelement(Tail) { MinOccurs = Zero; trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50151 "NB Break Again"
{
    // A text attribute before the rows and a Break in the last node of a row, for more than one import of one variable.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            textelement(Pre)
            {
                textattribute(Note) { trigger OnAfterAssignVariable() begin Log.Add('A.Note'); end; }
            }
            tableelement(Row; "NB Row")
            {
                fieldelement(Id; Row.Id) { }
                fieldelement(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

xmlport 50152 "NB Break Around Nested"
{
    // Break in a validated attribute of the outer row, then a nested row, then a text element of the outer row.
    Format = Xml; FormatEvaluate = Xml;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Row; "NB Row")
            {
                fieldattribute(Id; Row.Id) { }
                fieldattribute(Txt; Row.Txt) { trigger OnAfterAssignField() begin Log.Assigned('Txt', Format(Row.Txt, 0, 9)); currXMLport.Break(); end; }
                tableelement(Inner; "NB Rel")
                {
                    fieldelement(Code; Inner.Code) { }
                }
                textelement(Tail) { trigger OnAfterAssignVariable() begin Log.Add('A.Tail'); end; }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}
