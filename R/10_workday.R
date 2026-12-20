# Exploratory day-type DiD. Run from repository root. Calendar workday
# includes makeup days; closures remain a separate control as in 07b.
library(ggplot2)
d <- read.csv("data/clean/main_panel.csv")
d$date <- as.Date(d$date)
stopifnot(all(table(d$date,d$county)==1), nrow(d)==10010,
          all(d$workday %in% 0:1), all(d$weekend %in% 0:1))
months <- format(d$date,"%Y-%m")
# Remove date FE within each date. Keep county dummies and trends explicit
# so each monthly bootstrap re-estimates them with the correct weights.
C <- model.matrix(~factor(county),d)[,-1]
Tcounty <- C * as.numeric(d$date-as.Date("2023-07-01"))/365.25
Z <- with(d,cbind(did_main,temp_c_filled,rain_mm_filled,work_closure,C,
                  Tcounty,moto_crash_rate_a1a2))
Z <- apply(Z,2,function(z) z-ave(z,d$date))
blocks <- function(flag) {
  stopifnot(all(ave(flag,d$date)==flag))
  rows <- split(which(flag==1),months[flag==1])
  stopifnot(length(rows)==47)
  sapply(rows,function(i) as.vector(crossprod(Z[i,])))
}
fit <- function(v) {
  A <- matrix(v,ncol(Z))
  model <- function(k) {
    # Closure can have no variation in a resample.
    j <- which(diag(A)[seq_len(k)] > 0)
    stopifnot(j[1]==1)
    solve(A[j,j],A[j,ncol(Z)])[1]
  }
  c(M3=model(4+ncol(C)), M4=model(ncol(Z)-1))
}
set.seed(2023)
B <- 999
# Same 47 month draws for both groups and both calendar definitions.
W <- replicate(B,tabulate(sample.int(47,47,replace=TRUE),nbins=47))
analyse <- function(flag,labels,definition) {
  a <- blocks(flag)
  b <- blocks(1-flag)
  stopifnot(identical(colnames(a),colnames(b)))
  point <- c(fit(rowSums(a)),fit(rowSums(b)),fit(rowSums(a))-fit(rowSums(b)))
  x <- apply(a %*% W,2,fit)
  y <- apply(b %*% W,2,fit)
  ci <- t(apply(rbind(x,y,x-y),1,quantile,c(.025,.975)))
  data.frame(definition,group=rep(c(labels,"Difference"),each=2),
             model=names(point),estimate=unname(point),low=ci[,1],high=ci[,2],B,row.names=NULL)
}
out <- rbind(analyse(d$workday,c("Workdays","Non-workdays"),"Calendar"),
             analyse(1-d$weekend,c("Mon-Fri","Sat-Sun"),"Week"))
ref <- read.csv("figures/table4_did_point_estimates.csv")
stopifnot(max(abs(fit(rowSums(blocks(rep(1,nrow(d)))))-ref$did[3:4]))<1e-8)
print(out,digits=4)
write.csv(out,"figures/table7_workday.csv",row.names=FALSE)
g <- subset(out,definition=="Calendar")
g$group <- factor(g$group,levels=c("Difference","Non-workdays","Workdays"))
p <- ggplot(g,aes(estimate,group,colour=model))+
  geom_vline(xintercept=0,linetype=2,colour="grey50")+
  geom_pointrange(aes(xmin=low,xmax=high),position=position_dodge(.45),orientation="y")+
  scale_colour_manual(values=c("#006B78","#AB461B"),labels=c("M3: County and date FE","M4: FE + county trends"))+
  labs(title="Motorcycle crash rates on workdays and non-workdays",
       subtitle="Difference = workday DiD minus non-workday DiD",
       x="DiD estimate (casualty crashes per 100,000 residents per day)",y=NULL,colour=NULL,
       caption="95% percentile intervals from 999 paired calendar-month bootstrap draws. All seven counties retained.")+
  theme_minimal(base_size=13)+theme(legend.position="top",plot.title=element_text(face="bold"))
ggsave("figures/fig12_workday.png",p,width=10,height=5,dpi=300,bg="white")
