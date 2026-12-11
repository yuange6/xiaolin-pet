"""Deterministic alpha cleanup and frame packing, explicitly authorized by user.
Character RGB pixels are copied unchanged; no repainting, warping or recoloring.
Requires Pillow, numpy and opencv-python on the development machine only.
"""
import argparse,hashlib,json,math
from pathlib import Path
from PIL import Image
import cv2
import numpy as np

def prepare(source, destination, columns, rows):
    source=Path(source);destination=Path(destination)
    rgba=np.array(Image.open(source).convert("RGBA"))
    height,width=rgba.shape[:2]
    count,components,statistics,centers=cv2.connectedComponentsWithStats((rgba[:,:,3]>24).astype("uint8"),8)
    large=[i for i in range(1,count) if statistics[i,cv2.CC_STAT_AREA]>width*height/(columns*rows)*.08]
    if len(large)!=columns*rows:
        raise ValueError(f"Expected {columns*rows} separate sprites, found {len(large)}")
    by_cell={}
    for component in large:
        column=min(columns-1,int(centers[component][0]*columns/width));row=min(rows-1,int(centers[component][1]*rows/height))
        cell=row*columns+column
        if cell in by_cell:raise ValueError(f"Two sprites overlap grid cell {cell}")
        by_cell[cell]=component
    cell_width=max(math.ceil(width/columns),max(int(statistics[i,cv2.CC_STAT_WIDTH])+20 for i in large))
    cell_height=max(math.ceil(height/rows),max(int(statistics[i,cv2.CC_STAT_HEIGHT])+20 for i in large))
    output=Image.new("RGBA",(cell_width*columns,cell_height*rows))
    cells=[]
    for cell in range(columns*rows):
        component=by_cell[cell]
        mask=cv2.dilate((components==component).astype("uint8"),np.ones((5,5),"uint8"))
        yy,xx=np.where(mask)
        left=max(0,int(xx.min()));top=max(0,int(yy.min()));right=min(width,int(xx.max())+1);bottom=min(height,int(yy.max())+1)
        pixels=rgba[top:bottom,left:right].copy()
        keep=(mask[top:bottom,left:right]!=0)&(pixels[:,:,3]>=8)
        pixels[:,:,3]=np.where(keep,pixels[:,:,3],0)
        original=rgba[top:bottom,left:right]
        if not np.array_equal(pixels[:,:,:3][keep],original[:,:,:3][keep]):raise AssertionError("Character RGB pixels changed")
        frame=Image.fromarray(pixels)
        x=(cell%columns)*cell_width+(cell_width-frame.width)//2
        y=(cell//columns)*cell_height+cell_height-frame.height-8
        output.paste(frame,(x,y))
        cells.append({"index":cell,"source_bounds":[left,top,right,bottom],"packed_bounds":[x,y,frame.width,frame.height],"opaque_pixels":int(keep.sum()),"rgb_unchanged":True})
    destination.parent.mkdir(parents=True,exist_ok=True);output.save(destination)
    metadata={"source":source.name,"source_sha256":hashlib.file_digest(source.open("rb"),"sha256").hexdigest(),"columns":columns,"rows":rows,"cell_size":[cell_width,cell_height],"cells":cells}
    destination.with_suffix(".qc.json").write_text(json.dumps(metadata,ensure_ascii=False,indent=2),encoding="utf-8")
    return metadata

if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("source");parser.add_argument("destination");parser.add_argument("--columns",type=int,default=4);parser.add_argument("--rows",type=int,default=3);args=parser.parse_args()
    result=prepare(args.source,args.destination,args.columns,args.rows)
    print(json.dumps({"output":args.destination,"frames":len(result["cells"]),"rgb_unchanged":True},ensure_ascii=False))
