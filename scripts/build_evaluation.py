#!/usr/bin/env python3
"""Build the report, charts, editable slides and slide PDF from repository sources.

Install docs/requirements-docs.txt into a virtual environment first. The /tmp
fallback supports the isolated dependency download used during project authoring.
"""
from pathlib import Path
import os, sys, json, re, html

ROOT = Path(__file__).resolve().parents[1]
if Path('/tmp/fpga-docdeps').is_dir():
    sys.path.insert(0, '/tmp/fpga-docdeps')
os.environ.setdefault('MPLCONFIGDIR', str(ROOT / 'build/mplconfig'))
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch
from PIL import Image as PILImage
from reportlab.pdfgen import canvas
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (SimpleDocTemplate, Paragraph, Spacer, Table,
    TableStyle, Image, Preformatted, KeepTogether)
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE

OUT = ROOT / 'deliverables'
ASSETS = ROOT / 'docs/assets'
OUT.mkdir(exist_ok=True)
ASSETS.mkdir(exist_ok=True)
NAVY, CYAN, GREY, LIGHT, WHITE = '#10243A', '#087F9C', '#46586B', '#F3F7FA', '#FFFFFF'
FONT_DIR = Path('/usr/share/fonts/truetype/dejavu')
for name, file in [('Body','DejaVuSans.ttf'),('Bold','DejaVuSans-Bold.ttf'),('Mono','DejaVuSansMono.ttf')]:
    pdfmetrics.registerFont(TTFont(name, str(FONT_DIR / file)))
pdfmetrics.registerFontFamily('Body',normal='Body',bold='Bold',italic='Body',boldItalic='Bold')

def charts():
    plt.rcParams.update({'font.family':'DejaVu Sans','font.size':11,
        'axes.spines.top':False,'axes.spines.right':False,'axes.titleweight':'bold'})
    rows={r['architecture']:r for r in json.loads((ROOT/'results/architecture_comparison.json').read_text())}
    groups=[('Multipliers',['multiplier_radix2','multiplier_radix4'],['Radix-2','Radix-4\ncarry-save']),
            ('Dividers',['divider_restoring','divider_nonrestoring'],['Restoring','Non-restoring']),
            ('Matrix engines',['matrix_serial','matrix_parallel'],['Shared','7 columns'])]
    fig,axes=plt.subplots(1,3,figsize=(12.4,3.8),layout='constrained')
    for ax,(title,names,labels) in zip(axes,groups):
        values=[rows[n]['logic_elements'] for n in names]
        bars=ax.bar(labels,values,color=[NAVY,CYAN],width=.6)
        ax.set(title=title,ylabel='Logic elements',ylim=(0,max(values)*1.24))
        ax.bar_label(bars,labels=[f'{v:,}' for v in values],padding=5,fontsize=11)
        ax.yaxis.grid(True,alpha=.15);ax.set_axisbelow(True)
    fig.savefig(ASSETS/'resource_comparison.png',dpi=200)
    fig.savefig(ASSETS/'resource_comparison.svg');plt.close(fig)
    ns=[3,5,7];shared=[18*n**3 for n in ns];parallel=[18*n*n for n in ns]
    fig,ax=plt.subplots(figsize=(12.4,3.8),layout='constrained')
    x=list(range(3))
    b1=ax.bar([v-.18 for v in x],shared,.34,label='One shared multiplier',color=NAVY)
    b2=ax.bar([v+.18 for v in x],parallel,.34,label='Seven column lanes',color=CYAN)
    ax.bar_label(b1,padding=4);ax.bar_label(b2,padding=4)
    ax.set(xticks=x,xticklabels=['3x3','5x5','7x7'],ylabel='Computation cycles',ylim=(0,7400))
    ax.legend(frameon=False,loc='upper left');ax.yaxis.grid(True,alpha=.15);ax.set_axisbelow(True)
    fig.savefig(ASSETS/'matrix_cycles.png',dpi=200)
    fig.savefig(ASSETS/'matrix_cycles.svg');plt.close(fig)
    fig,ax=plt.subplots(figsize=(12.4,2.4),layout='constrained')
    ax.set(xlim=(0,13),ylim=(0,2));ax.axis('off')
    labels=['SW / KEY\ncontrols','Synchronize\n& debounce','Operand\nregisters','Selected\narithmetic core','Latched result\n& paged HEX']
    for i,label in enumerate(labels):
        x=.15+i*2.6
        ax.add_patch(FancyBboxPatch((x,.65),2.25,.85,boxstyle='round,pad=.08',fc=NAVY if i==3 else LIGHT,ec=CYAN,lw=1.4))
        ax.text(x+1.125,1.075,label,ha='center',va='center',color=WHITE if i==3 else NAVY,fontsize=12)
        if i<4:ax.annotate('',xy=(x+2.55,1.075),xytext=(x+2.33,1.075),arrowprops={'arrowstyle':'->','color':CYAN,'lw':1.5})
    ax.text(6.5,.15,'50 MHz clock  |  start / busy / done / error  |  integer and matrix storage',ha='center',color=GREY,fontsize=11)
    fig.savefig(ASSETS/'system_architecture.png',dpi=200)
    fig.savefig(ASSETS/'system_architecture.svg');plt.close(fig)

def inline(text):
    text=html.escape(text)
    text=re.sub(r'\*\*(.+?)\*\*',r'<b>\1</b>',text)
    text=re.sub(r'`(.+?)`',r'<font name="Mono">\1</font>',text)
    return text

def report():
    styles=getSampleStyleSheet()
    for name in ['Normal','BodyText']:
        styles[name].fontName='Body';styles[name].fontSize=9.3;styles[name].leading=14
        styles[name].textColor=colors.HexColor(NAVY)
    for name,size in [('Title',23),('Heading1',15),('Heading2',12)]:
        styles[name].fontName='Bold';styles[name].fontSize=size;styles[name].leading=size*1.3
        styles[name].textColor=colors.HexColor(NAVY);styles[name].spaceBefore=14;styles[name].spaceAfter=8
        styles[name].keepWithNext=True
    small=ParagraphStyle('Small',parent=styles['BodyText'],fontSize=7.8,leading=11)
    code=ParagraphStyle('Code',fontName='Mono',fontSize=8,leading=12,backColor=colors.HexColor(LIGHT),borderPadding=8)
    doc=SimpleDocTemplate(str(OUT/'final_report.pdf'),pagesize=A4,rightMargin=42,leftMargin=42,topMargin=48,bottomMargin=45,
        title='Configurable Arithmetic on the DE2-115',author='Individual Project')
    lines=(ROOT/'docs/final_report.md').read_text().splitlines();story=[];i=0
    while i<len(lines):
        line=lines[i].strip()
        if not line:i+=1;continue
        if line.startswith('```'):
            block=[];i+=1
            while i<len(lines) and not lines[i].startswith('```'):block.append(lines[i]);i+=1
            story.extend([Preformatted('\n'.join(block),code),Spacer(1,10)]);i+=1;continue
        if line.startswith('|'):
            data=[]
            while i<len(lines) and lines[i].strip().startswith('|'):
                row=[v.strip() for v in lines[i].strip().strip('|').split('|')]
                if not all(re.fullmatch(r'[-: ]+',v or '-') for v in row):data.append(row)
                i+=1
            n=len(data[0]);width=doc.width/n
            header_style=ParagraphStyle('TH',parent=small,textColor=colors.white,fontName='Bold')
            cells=[[Paragraph(inline(v),header_style if ri==0 else small) for v in row] for ri,row in enumerate(data)]
            table=Table(cells,colWidths=[width]*n,repeatRows=1,hAlign='LEFT')
            table.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),colors.HexColor(NAVY)),
                ('ROWBACKGROUNDS',(0,1),(-1,-1),[colors.white,colors.HexColor(LIGHT)]),
                ('VALIGN',(0,0),(-1,-1),'TOP'),('LEFTPADDING',(0,0),(-1,-1),7),
                ('RIGHTPADDING',(0,0),(-1,-1),7),('TOPPADDING',(0,0),(-1,-1),7),('BOTTOMPADDING',(0,0),(-1,-1),7)]))
            story.extend([table,Spacer(1,12)]);continue
        if line.startswith('!['):
            match=re.match(r'!\[(.*?)\]\((.*?)\)',line)
            path=ROOT/'docs'/match.group(2)
            w,h=PILImage.open(path).size
            story.extend([Image(str(path),width=doc.width,height=doc.width*h/w),Spacer(1,10)]);i+=1;continue
        if re.match(r'^\d+\. ',line):
            story.extend([Paragraph(inline(line),styles['BodyText']),Spacer(1,6)]);i+=1;continue
        if line.startswith('# '):story.append(Paragraph(inline(line[2:]),styles['Title']))
        elif line.startswith('## '):story.append(Paragraph(inline(line[3:]),styles['Heading1']))
        elif line.startswith('### '):story.append(Paragraph(inline(line[4:]),styles['Heading2']))
        else:
            chunk=[line];i+=1
            while i<len(lines) and lines[i].strip() and not lines[i].startswith(('#','|','```','![')):
                chunk.append(lines[i].strip());i+=1
            story.extend([Paragraph(inline(' '.join(chunk)),styles['BodyText']),Spacer(1,8)]);continue
        i+=1
    def footer(c,d):
        c.setFont('Body',8);c.setFillColor(colors.HexColor(GREY))
        c.drawString(42,24,'DE2-115 | Configurable arithmetic | Evaluation report')
        c.drawRightString(A4[0]-42,24,str(d.page))
    doc.build(story,onFirstPage=footer,onLaterPages=footer)

class SlideWriter:
    def __init__(self,name='presentation'):
        self.name=name
        self.prs=Presentation();self.prs.slide_width=Inches(13.333333);self.prs.slide_height=Inches(7.5)
        self.pdf=canvas.Canvas(str(OUT/(name+'.pdf')),pagesize=(960,540))
        self.pdf.setTitle('Configurable Arithmetic on the DE2-115')
    def rect(self,x,y,w,h,fill,line=None):
        shape=self.slide.shapes.add_shape(MSO_SHAPE.RECTANGLE,Inches(x),Inches(y),Inches(w),Inches(h))
        shape.fill.solid();shape.fill.fore_color.rgb=RGBColor.from_string(fill.lstrip('#'))
        shape.line.fill.background() if line is None else None
        self.pdf.setFillColor(colors.HexColor(fill));self.pdf.rect(x*72,540-(y+h)*72,w*72,h*72,fill=1,stroke=0)
    def text(self,x,y,w,h,text,size=22,color=NAVY,bold=False,mono=False):
        tb=self.slide.shapes.add_textbox(Inches(x),Inches(y),Inches(w),Inches(h));tf=tb.text_frame
        tf.word_wrap=True;tf.margin_left=tf.margin_right=0;tf.margin_top=tf.margin_bottom=0
        for i,line in enumerate(text.split('\n')):
            p=tf.paragraphs[0] if i==0 else tf.add_paragraph();p.text=line
            p.font.name='DejaVu Sans Mono' if mono else 'DejaVu Sans';p.font.size=Pt(size);p.font.bold=bold
            p.font.color.rgb=RGBColor.from_string(color.lstrip('#'));p.space_after=Pt(size*.35)
        font='Mono' if mono else ('Bold' if bold else 'Body')
        self.pdf.setFont(font,size);self.pdf.setFillColor(colors.HexColor(color))
        yy=540-y*72-size
        for line in text.split('\n'):
            words=line.split();buf=''
            for word in words:
                cand=(buf+' '+word).strip()
                if pdfmetrics.stringWidth(cand,font,size)>w*72 and buf:
                    self.pdf.drawString(x*72,yy,buf);yy-=size*1.3;buf=word
                else:buf=cand
            self.pdf.drawString(x*72,yy,buf);yy-=size*1.65
    def image(self,path,x,y,w):
        self.slide.shapes.add_picture(str(path),Inches(x),Inches(y),width=Inches(w))
        iw,ih=PILImage.open(path).size;h=w*ih/iw
        self.pdf.drawImage(str(path),x*72,540-(y+h)*72,w*72,h*72,mask='auto')
    def bullets(self,points,x=.7,y=1.7,w=11.9,size=23,gap=.9):
        for j,t in enumerate(points):
            self.rect(x,y+j*gap+.12,.07,.10,CYAN)
            self.text(x+.22,y+j*gap,w-.22,gap-.05,t,size=size)
    def table(self,headers,rows,x=.7,y=1.6,width=11.9,rowh=.76,size=16):
        n=len(headers);cw=width/n
        for r,row in enumerate([headers]+rows):
            self.rect(x,y+r*rowh,width,rowh,NAVY if r==0 else (WHITE if r%2 else '#E8F0F5'))
            for c,t in enumerate(row):self.text(x+c*cw+.12,y+r*rowh+.1,cw-.24,rowh-.15,t,size,WHITE if r==0 else NAVY,bold=r==0)
    def add(self,s,index,total):
        self.slide=self.prs.slides.add_slide(self.prs.slide_layouts[6])
        cover=s['kind']=='cover';self.rect(0,0,13.3334,7.5,NAVY if cover else LIGHT)
        if cover:
            self.rect(.7,1.04,.85,.09,CYAN)
            self.text(.7,1.4,12,2.1,s['title'],43,WHITE,True)
            self.text(.75,3.8,11.9,1.1,s['subtitle'],23,'#C6E8F0')
            for j,(v,l) in enumerate([('50 MHz','Validated clock'),('0 DSP','Own arithmetic RTL'),('5 widths','Runtime selection')]):
                self.text(.75+j*4.15,5.65,3.9,.5,v,29,WHITE,True);self.text(.75+j*4.15,6.25,3.9,.4,l,15,'#C6E8F0')
        else:
            self.rect(0,0,.13,7.5,CYAN);self.text(.7,.42,12,1.0,s['title'],29,NAVY,True)
            kind=s['kind']
            if kind=='cards':
                for j,(tag,heading,body) in enumerate(s['cards']):
                    x=.7+j*4.12;self.rect(x,1.8,3.92,3.8,WHITE)
                    self.text(x+.2,2.05,3.5,.6,tag,13,CYAN,True)
                    self.text(x+.2,2.85,3.5,1.15,heading,23,NAVY,True)
                    self.text(x+.2,4.2,3.5,1.1,body,18,GREY)
            elif kind=='split':
                for j,key in enumerate(['left','right']):
                    x=.7+j*6.2;self.rect(x,1.65,5.95,4.65,WHITE)
                    self.text(x+.22,1.93,5.5,.5,s[key+'_title'],16,CYAN,True)
                    self.bullets(s[key],x=x+.24,y=2.65,w=5.45,size=19,gap=.82)
            elif kind=='equations':
                self.rect(.7,1.65,11.9,2.55,WHITE)
                for j,eq in enumerate(s['equations']):self.text(.95,1.93+j*.7,11.35,.6,eq,20,NAVY,False,True)
                self.bullets(s['points'],y=4.65,size=21,gap=.9)
            elif kind=='figure':
                self.image(ASSETS/s['figure'],.7,1.55,11.9)
                y=4.45 if s['figure']=='system_architecture.png' else 5.35
                self.bullets(s.get('points',[]),y=y,size=17,gap=.60)
            elif kind=='fit':
                for j,(value,label) in enumerate(s['cards']):
                    x=.7+(j%2)*6.2;y=1.65+(j//2)*1.55
                    self.rect(x,y,5.95,1.35,WHITE);self.text(x+.2,y+.15,5.5,.55,value,30,CYAN,True)
                    self.text(x+.2,y+.83,5.5,.35,label,16,GREY)
                self.bullets(s['points'],y=5.05,size=19,gap=.7)
            elif kind=='table':self.table(s['headers'],s['rows'],rowh=.84,size=15)
            elif kind=='matrix':
                for j,key in enumerate(['a','b','c']):
                    x=.7+j*4.13;self.rect(x,1.7,3.93,2.9,WHITE)
                    self.text(x+.22,1.92,3.5,.4,key.upper(),18,CYAN,True)
                    txt='\n'.join('  '.join(f'{n:3}' for n in row) for row in s[key])
                    self.text(x+.25,2.55,3.5,1.9,txt,23,NAVY,False,True)
                self.bullets(s['points'],y=4.95,size=21,gap=.7)
            elif kind=='commands':
                self.rect(.7,1.6,11.9,2.05,NAVY)
                self.text(.95,1.85,11.4,1.7,'\n'.join(s['commands']),17,WHITE,False,True)
                self.bullets(s['points'],y=4.05,size=18,gap=.72)
            else:self.bullets(s['points'],y=1.85,size=23,gap=1.05)
            if s.get('note'):self.text(.75,6.72,11.8,.4,s['note'],10,GREY)
            self.text(.75,7.18,11,.2,'DE2-115  |  Configurable arithmetic  |  Source and evidence in repository',9,GREY)
            self.text(12,7.15,.6,.25,f'{index}/{total}',10,GREY)
        self.slide.notes_slide.notes_text_frame.text=s.get('notes','')
        self.pdf.showPage()
    def save(self):self.prs.save(str(OUT/(self.name+'.pptx')));self.pdf.save()

def main():
    s=json.loads((ROOT/'results/verification_summary.json').read_text())
    assert s['logic_elements']==18083 and s['setup_slack_ns']==5.206
    assert len(json.loads((ROOT/'results/board_functional_tests.json').read_text())['tests'])==17
    charts();report();writer=SlideWriter()
    slides=json.loads((ROOT/'docs/presentation.json').read_text())
    for i,s in enumerate(slides,1):writer.add(s,i,len(slides))
    writer.save()
    ppa_slide=next((s for s in slides if s['title']=='PPA for the selected integrated design'),None)
    if ppa_slide:
        ppa=SlideWriter('ppa_summary');ppa.add(ppa_slide,1,1);ppa.save()
    (OUT/'README.txt').write_text('Evaluation package\n\nfinal_report.pdf: technical report\npresentation.pptx: editable slides with presenter notes\npresentation.pdf: portable slide copy\n\nSource: docs/ and scripts/build_evaluation.py\nViva preparation: docs/viva_notes.md\nRecording plan: docs/demo_and_recording.md\nHardware confirmations: results/board_functional_tests.json\n')
    print('Generated report PDF and',len(slides),'presentation slides in',OUT)

if __name__=='__main__':main()
