from pydantic import BaseModel,Field
class LoginIn(BaseModel):
 username:str=Field(min_length=3,max_length=32,pattern=r"^[A-Za-z0-9_.-]+$")
 password:str=Field(min_length=1,max_length=128)
class PlanIn(BaseModel):
 name:str=Field(min_length=2,max_length=80)
 description:str=Field(default="",max_length=500)
 price_toman:int=Field(ge=0,le=10000000000)
 duration_days:int=Field(ge=1,le=3650)
class TicketIn(BaseModel):
 subject:str=Field(min_length=3,max_length=120)
 message:str=Field(min_length=5,max_length=3000)
class ReplyIn(BaseModel):
 reply:str=Field(min_length=1,max_length=3000)
