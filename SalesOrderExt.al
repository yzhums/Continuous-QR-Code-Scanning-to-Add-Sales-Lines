pageextension 50128 SalesOrderExt extends "Sales Order"
{
    layout
    {
        addbefore(General)
        {
            // Declare the user control based on the CameraBarcodeScannerProviderAddIn control add-in
            usercontrol(BarcodeControl; CameraBarcodeScannerProviderAddIn) // Step 1
            {
                ApplicationArea = All;

                // The ControlAddInReady event is raised when the control add-in is ready to be used. 
                trigger ControlAddInReady(IsSupported: Boolean)
                begin
                    // Set the CameraBarcodeScannerAvailable variable to the value of the IsSupported parameter
                    CameraBarcodeScannerAvailable := IsSupported; // Step 2
                end;

                // The BarcodeAvailable event is raised when a barcode is available.    
                trigger BarcodeAvailable(Barcode: Text; Format: Text)
                var
                    SalesLine: Record "Sales Line";
                    LotNoInfo: Record "Lot No. Information";
                begin
                    //Message(Barcode);// Step 4
                    LotNoInfo.Reset();
                    LotNoInfo.SetRange("Lot No.", Barcode);
                    if LotNoInfo.FindFirst() then begin
                        SalesLine.Init();
                        SalesLine.Validate("Document Type", Rec."Document Type");
                        SalesLine.Validate("Document No.", Rec."No.");
                        SalesLine.Validate("Line No.", GetSalesLineLastLineNo(Rec) + 10000);
                        SalesLine.Validate("Type", SalesLine.Type::Item);
                        SalesLine.Validate("No.", LotNoInfo."Item No.");
                        SalesLine.Validate("Quantity", 1);
                        SalesLine.Insert(true);
                    end else
                        Message('Lot No. %1 not found.', Barcode);

                    // Continious scanning                    
                    CurrPage.BarcodeControl.RequestBarcodeAsync(); // Step 5
                end;

                // The BarcodeFailure event is raised on a failure
                trigger BarcodeFailure(Reason: Enum BarcodeFailure)
                begin
                    case Reason of
                        Reason::Cancel:
                            Message('Canceled');
                        Reason::NoBarcode:
                            Message('No Barcode');
                        Reason::Error:
                            Message('Error');
                    end;
                end;
            }
        }
    }

    actions
    {
        addbefore(Post)
        {
            action(ScanBarcode)
            {
                ApplicationArea = All;
                Promoted = true;
                PromotedCategory = Process;
                Caption = 'Scan Barcode';
                Image = ViewDocumentLine;

                trigger OnAction()
                begin
                    // Request a barcode
                    CurrPage.BarcodeControl.RequestBarcodeAsync(); // Step 3
                end;
            }
        }
    }

    var
        CameraBarcodeScannerAvailable: Boolean;

    local procedure GetSalesLineLastLineNo(var SalesHeader: Record "Sales Header"): Integer
    var
        SalesLine: Record "Sales Line";
    begin
        SalesLine.Reset();
        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        SalesLine.SetCurrentKey("Line No.");
        if SalesLine.FindLast() then
            exit(SalesLine."Line No.");
        exit(0);
    end;
}
