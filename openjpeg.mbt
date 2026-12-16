///|
#cfg(target="js")
extern "js" fn run_openjpeg(
  input : Bytes,
  width : Int32,
  height : Int32,
) -> Bytes? =
  #| (input,w,h) => {
  #|   const program = [
  #|     "import io,sys",
  #|     "from PIL import Image",
  #|     "data=sys.stdin.buffer.read()",
  #|     "w,h=map(int,sys.argv[1:])",
  #|     "if w:",
  #|     "    im=Image.frombytes('I;16',(w,h),data,'raw','I;16B')",
  #|     "    output=io.BytesIO()",
  #|     "    im.save(output,format='JPEG2000',no_jp2=True,num_resolutions=1)",
  #|     "    sys.stdout.buffer.write(output.getvalue())",
  #|     "else:",
  #|     "    im=Image.open(io.BytesIO(data),formats=['JPEG2000'])",
  #|     "    import numpy as np",
  #|     "    a=np.asarray(im)",
  #|     "    depth=data[42]+1",
  #|     "    assert a.ndim==2 and a.size<=10000000 and a.dtype.kind=='u'",
  #|     "    sys.stdout.buffer.write((a >> (8*a.itemsize-depth)).astype('>u2').tobytes())"
  #|   ].join("\n");
  #|   const result=require('node:child_process').spawnSync('python',['-P','-c',program,String(w),String(h)],
  #|       {input,timeout:30000,maxBuffer:64000000,windowsHide:true});
  #|   return result.status===0 ? result.stdout : undefined;
  #| }

///|
#cfg(target="js")
pub fn openjpeg_decode(stream : Bytes) -> Bytes? {
  run_openjpeg(stream, 0, 0)
}

///|
#cfg(target="js")
pub fn openjpeg_encode(raw : Bytes, width : Int32, height : Int32) -> Bytes? {
  run_openjpeg(raw, width, height)
}
