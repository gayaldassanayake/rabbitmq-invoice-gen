import xlibb/pdfbox;

// TODO: make this a sub module
public function generatePDF(InvoiceWithTax invoice, string filePath) returns error? {
    pdfbox:PDDocument document = new();
    pdfbox:PDRectangle size = pdfbox:A4;
    pdfbox:PDPage page = new(size);
    document.addPage(page);

    pdfbox:PDPageContentStream contentStream = check new(document, page);

    float y = 750;
    float margin = 50;

    check contentStream.setFont(pdfbox:HELVETICA, 18);
    check contentStream.beginText();
    check contentStream.newLineAtOffset(margin, y);
    check contentStream.showText("Invoice");
    check contentStream.endText();

    y = y - 40;

    check contentStream.setFont(pdfbox:HELVETICA, 12);
    check drawText(contentStream, margin, y, "Invoice Number: " + invoice.invoiceNumber);
    y = y - 20;
    check drawText(contentStream, margin, y, "Client Name: " + invoice.clientName);
    y = y - 20;
    check drawText(contentStream, margin, y, "Client Address: " + invoice.clientAddress);
    y = y - 20;
    check drawText(contentStream, margin, y, "Date: " + invoice.date);
    y = y - 40;

    check drawText(contentStream, margin, y, "Item Code");
    check drawText(contentStream, margin + 60, y, "Description");
    check drawText(contentStream, margin + 220, y, "Quantity");
    check drawText(contentStream, margin + 270, y, "Price");
    check drawText(contentStream, margin + 320, y, "Tax Amount");
    check drawText(contentStream, margin + 400, y, "Subtotal");
    y = y - 20;

    check contentStream.setStrokingColorRGB(0.2, 0.2, 0.2);
    check contentStream.moveTo(margin, y);
    check contentStream.lineTo(margin + 440, y);
    check contentStream.stroke();

    y = y - 20;
    foreach LineItemWithTax item in invoice.lineItems {
        check drawText(contentStream, margin, y, item.itemCode);
        check drawText(contentStream, margin + 60, y, item.description);
        check drawText(contentStream, margin + 220, y, item.quantity.toString());
        check drawText(contentStream, margin + 270, y, item.unitPrice.toString());
        check drawText(contentStream, margin + 320, y, item.tax.toString());
        check drawText(contentStream, margin + 400, y, item.subtotal.toString());
        y = y - 20;
    }
    check contentStream.clip();
    check contentStream.close();
    check document.save(filePath);
    check document.close();
}

function drawText(pdfbox:PDPageContentStream contentStream, float x, float y, string text) returns error? {
    check contentStream.beginText();
    check contentStream.setFont(pdfbox:HELVETICA, 12);
    check contentStream.newLineAtOffset(x, y);
    check contentStream.showText(text);
    check contentStream.endText();
}
